#!/usr/bin/env python3
"""meander-core bluetooth agent: confirm Bluetooth pairing in a notification.

Registers an org.bluez.Agent1 (DisplayYesNo) as BlueZ's default agent while it
runs. Pairing asks with Accept / Reject buttons; nothing is accepted by itself,
and a locked session, a timeout or a dismissed notification rejects. Off by
default: Omarchy has its own agent (bt-agent.service, which accepts while its
Bluetooth panel is searching), and BlueZ goes back to it when this one ends.

Needs python-dbus and python-gobject; exits with 1 without them.
"""
import json
import os
import signal
import sys

try:
    import dbus
    import dbus.service
    from dbus.mainloop.glib import DBusGMainLoop
    from gi.repository import GLib
except ImportError as e:
    print("meander-core: the Bluetooth pairing agent needs python-dbus and python-gobject (%s)" % e, file=sys.stderr)
    sys.exit(1)

PATH = "/dev/meander/agent"
AGENT = "org.bluez.Agent1"
TIMEOUT_MS = 30000
HOME = os.path.expanduser("~")
CONFIG = os.environ.get("XDG_CONFIG_HOME") or os.path.join(HOME, ".config")
SETTINGS = os.environ.get("QS_SETTINGS") or os.path.join(CONFIG, "meander", "settings.json")
RUN = os.environ.get("QS_RUN_DIR") or os.path.join(os.environ.get("XDG_RUNTIME_DIR") or "/tmp", "meander")
LANGUAGES = os.path.join(os.path.dirname(os.path.realpath(__file__)), "..", "..", "assets", "languages")


class Rejected(dbus.DBusException):
    _dbus_error_name = "org.bluez.Error.Rejected"


class Canceled(dbus.DBusException):
    _dbus_error_name = "org.bluez.Error.Canceled"


def read(path):
    try:
        with open(path, encoding="utf-8") as f:
            return json.load(f)
    except (OSError, ValueError):
        return {}


def t(key, **values):
    lang = (read(SETTINGS).get("general") or {}).get("language") or "en"
    for code in (lang, "en"):
        table = read(os.path.join(LANGUAGES, "%s.json" % code))
        for part in ("network", "bluetooth", "agent", key):
            table = table.get(part) if isinstance(table, dict) else None
        if isinstance(table, str) and table:
            for name, value in values.items():
                table = table.replace("{%s}" % name, value)
            return table
    return key


def locked():
    return os.path.exists(os.path.join(RUN, "lock", "locked"))


class Agent(dbus.service.Object):
    def __init__(self, system, session):
        super().__init__(system, PATH)
        self.system, self.session = system, session
        self.prompts = {}   # notification id -> (accept, reject, timeout source)
        self.shown = {}     # device -> id of the code notification
        session.add_signal_receiver(self.on_action, "ActionInvoked", "org.freedesktop.Notifications")
        session.add_signal_receiver(self.on_closed, "NotificationClosed", "org.freedesktop.Notifications")

    def notifications(self):
        return dbus.Interface(self.session.get_object("org.freedesktop.Notifications", "/org/freedesktop/Notifications"),
                              "org.freedesktop.Notifications")

    def device(self, path):
        try:
            p = dbus.Interface(self.system.get_object("org.bluez", path), "org.freedesktop.DBus.Properties").GetAll("org.bluez.Device1")
        except dbus.DBusException:
            p = {}
        return str(p.get("Alias") or p.get("Name") or p.get("Address") or "Bluetooth device"), bool(p.get("Trusted", False))

    def notify(self, title, body, actions=(), urgency=2, replaces=0, expire=0):
        return int(self.notifications().Notify("Bluetooth", dbus.UInt32(replaces), "bluetooth", title, body,
                                               dbus.Array(actions, signature="s"),
                                               dbus.Dictionary({"urgency": dbus.Byte(urgency)}, signature="sv"), expire))

    def ask(self, title, body, ok, fail):
        if locked():
            return fail(Rejected("session is locked"))
        try:
            nid = self.notify(title, body, ["accept", t("accept"), "reject", t("reject")])
        except dbus.DBusException as e:
            return fail(Rejected("cannot show the request: %s" % e))
        self.prompts[nid] = (ok, fail, GLib.timeout_add(TIMEOUT_MS, self.expire, nid))

    def finish(self, nid, accepted, error=None):
        prompt = self.prompts.pop(int(nid), None)
        if not prompt:
            return
        ok, fail, source = prompt
        GLib.source_remove(source)
        ok() if accepted else fail(error or Rejected("pairing request rejected"))
        self.close(nid)

    def close(self, nid):
        try:
            self.notifications().CloseNotification(dbus.UInt32(nid))
        except dbus.DBusException:
            pass

    def expire(self, nid):
        ok, fail, _ = self.prompts.pop(nid)
        fail(Rejected("pairing request timed out"))
        self.close(nid)
        return False

    def on_action(self, nid, action):
        self.finish(nid, str(action) == "accept")

    def on_closed(self, nid, _reason):
        self.finish(nid, False)

    def cancel_all(self):
        for nid in list(self.prompts):
            self.finish(nid, False, Canceled("pairing request canceled"))
        for nid in self.shown.values():
            self.close(nid)
        self.shown.clear()

    def show_code(self, device, code):
        if locked():
            return
        name, _ = self.device(device)
        try:
            self.shown[device] = self.notify(t("display_title", name=name), t("type_code", code=code, name=name),
                                             replaces=self.shown.get(device, 0), expire=TIMEOUT_MS)
        except dbus.DBusException as e:
            print("meander-core: cannot show the Bluetooth code: %s" % e, file=sys.stderr)

    def no_pin(self, device):
        if not locked():
            name, _ = self.device(device)
            try:
                self.notify(t("display_title", name=name), t("pin_unsupported", name=name), urgency=1, expire=-1)
            except dbus.DBusException:
                pass
        raise Rejected("typing a code is not supported")

    @dbus.service.method(AGENT, in_signature="", out_signature="")
    def Release(self):
        self.cancel_all()

    @dbus.service.method(AGENT, in_signature="", out_signature="")
    def Cancel(self):
        self.cancel_all()

    @dbus.service.method(AGENT, in_signature="o", out_signature="s")
    def RequestPinCode(self, device):
        self.no_pin(device)

    @dbus.service.method(AGENT, in_signature="o", out_signature="u")
    def RequestPasskey(self, device):
        self.no_pin(device)

    @dbus.service.method(AGENT, in_signature="os", out_signature="")
    def DisplayPinCode(self, device, code):
        self.show_code(device, str(code))

    @dbus.service.method(AGENT, in_signature="ouq", out_signature="")
    def DisplayPasskey(self, device, passkey, entered):
        self.show_code(device, "%06d" % passkey + (" (%d/6)" % min(entered, 6) if entered else ""))

    @dbus.service.method(AGENT, in_signature="ou", out_signature="", async_callbacks=("ok", "fail"))
    def RequestConfirmation(self, device, passkey, ok, fail):
        name, _ = self.device(device)
        self.ask(t("pair_title", name=name), t("confirm_body", code="%06d" % passkey, name=name), ok, fail)

    @dbus.service.method(AGENT, in_signature="o", out_signature="", async_callbacks=("ok", "fail"))
    def RequestAuthorization(self, device, ok, fail):
        name, _ = self.device(device)
        self.ask(t("pair_title", name=name), t("authorize_body", name=name), ok, fail)

    @dbus.service.method(AGENT, in_signature="os", out_signature="", async_callbacks=("ok", "fail"))
    def AuthorizeService(self, device, _uuid, ok, fail):
        name, trusted = self.device(device)
        if trusted:
            return ok()
        self.ask(t("service_title", name=name), t("service_body", name=name), ok, fail)


def main():
    DBusGMainLoop(set_as_default=True)
    system, session = dbus.SystemBus(), dbus.SessionBus()
    agent = Agent(system, session)
    loop = GLib.MainLoop()

    def register(owner):
        agent.cancel_all()
        if not owner:
            return
        try:
            manager = dbus.Interface(system.get_object("org.bluez", "/org/bluez"), "org.bluez.AgentManager1")
            manager.RegisterAgent(PATH, "DisplayYesNo")
            manager.RequestDefaultAgent(PATH)
        except dbus.DBusException as e:
            print("meander-core: cannot register the Bluetooth agent: %s" % e, file=sys.stderr)

    # Calls now with the current owner ("" without BlueZ) and on every restart.
    system.watch_name_owner("org.bluez", register)
    for sig in (signal.SIGTERM, signal.SIGINT):
        GLib.unix_signal_add(GLib.PRIORITY_HIGH, sig, loop.quit)
    loop.run()
    agent.cancel_all()


if __name__ == "__main__":
    main()
