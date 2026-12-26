#!/usr/bin/env python3
"""meander-core watch network: what the network popout shows, on every change.

    {"connectivity": "full", "interfaces": {"wlan0": {"ipv4": "...", "frequency": 5180}}}

One line now and one per change. Connectivity is NetworkManager's (as nmcli
names it, "unknown" without it); addresses come from `ip`, Wi-Fi frequencies
(MHz) from `iw`. `ip monitor` tells when to look again, with a slow recheck for
roaming between bands, which it doesn't report.
"""
import json
import os
import re
import select
import shutil
import signal
import subprocess
import sys

RECHECK_S = 10


def run(*cmd):
    try:
        return subprocess.run(cmd, capture_output=True, text=True, timeout=3).stdout
    except (OSError, subprocess.SubprocessError):
        return ""


def connectivity():
    if not shutil.which("nmcli"):
        return "unknown"
    return run("nmcli", "-t", "-g", "CONNECTIVITY", "general").strip() or "unknown"


def interfaces():
    out = {}
    try:
        listed = json.loads(run("ip", "-j", "-4", "addr") or "[]")
    except ValueError:
        listed = []
    for item in listed:
        name = item.get("ifname")
        addr = next((a.get("local") for a in item.get("addr_info", []) if a.get("local")), None)
        if name and addr:
            out.setdefault(name, {})["ipv4"] = addr
    if shutil.which("iw"):
        for name in sorted(os.listdir("/sys/class/net")):
            if not os.path.isdir("/sys/class/net/%s/wireless" % name):
                continue
            m = re.search(r"^\s*freq:\s*([0-9]+)", run("iw", "dev", name, "link"), re.M)
            if m:
                out.setdefault(name, {})["frequency"] = int(m.group(1))
    return out


def state():
    return json.dumps({"connectivity": connectivity(), "interfaces": interfaces()})


def main():
    last = state()
    print(last, flush=True)
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(0))
    monitor = subprocess.Popen(["ip", "monitor", "address", "link", "route"],
                               stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
    fd = monitor.stdout.fileno()
    alive = True
    try:
        while True:
            ready, _, _ = select.select([fd] if alive else [], [], [], RECHECK_S)
            # A change comes as a burst of lines: take it whole.
            while ready:
                if not os.read(fd, 65536):
                    alive = False
                    break
                ready, _, _ = select.select([fd], [], [], 0.3)
            now = state()
            if now != last:
                last = now
                print(now, flush=True)
    except (BrokenPipeError, KeyboardInterrupt):
        pass
    finally:
        monitor.terminate()


if __name__ == "__main__":
    main()
