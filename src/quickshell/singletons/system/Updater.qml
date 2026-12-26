pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../../"

Singleton {
    id: root

    property bool isChecking: false
    property string localVersion: "2.0.0"
    property string remoteVersion: ""
    property bool updateAvailable: false
    property string lastNotifiedVersion: ""

    property string stateVersion: ""
    property string packageVersion: ""

    property string state: "idle"
    property string kind: "external"
    property string tier: ""
    property var reasons: []
    property real progress: 0.0
    property int filesDone: 0
    property int filesTotal: 0
    property string errorCode: ""
    property string errorMessage: ""
    property string logPath: ""
    property string rolledBackFrom: ""
    property string rolledBackTo: ""
    property string rollbackReason: ""
    property bool rollbackDismissed: false
    property bool terminalMissing: false

    property bool _started: false
    property string _lastNotifiedKey: ""

    // Meander: upstream's own updater (staged versions, activation, rollback)
    // belongs to its installer and is not carried over. Meander is a git
    // checkout, so this keeps upstream's interface over updater.py, which
    // compares version.txt with the repository's, and `meander update` in an
    // Omarchy terminal does the rest. States used: idle, checking, available.
    readonly property string checkScript: Caching.meanderDir ? (Caching.meanderDir + "/scripts/updater.py") : ""
    readonly property int checkIntervalMs: {
        let raw = Quickshell.env("MEANDER_UPDATE_CHECK_INTERVAL");
        let secs = raw ? parseFloat(raw) : 3600;
        if (isNaN(secs) || secs < 5) secs = 3600;
        return Math.round(secs * 1000);
    }
    function start() {
        if (root._started) return;
        root._started = true;
        if (root.checkScript) delayProc.running = true;
    }

    function syncLocalVersion() {
        if (root.stateVersion !== "") {
            root.localVersion = root.stateVersion;
        } else if (root.packageVersion !== "") {
            root.localVersion = root.packageVersion;
        }
    }

    function formatReason(reason) {
        if (!reason) return "";
        if (reason === "system_rev") return I18n.t("updater.reasons.system_rev") || "System packages or configuration";
        if (reason === "quickshell") return I18n.t("updater.reasons.quickshell") || "Newer Quickshell version";
        if (reason === "ski") return I18n.t("updater.reasons.ski") || "Newer Ski version";
        if (reason.indexOf("migration:") === 0) {
            return I18n.t("updater.reasons.migration", { id: reason.substring("migration:".length) }) || "System migration";
        }
        if (reason.indexOf("build:") === 0) {
            return I18n.t("updater.reasons.build", { name: reason.substring("build:".length) }) || "Building daemon from source";
        }
        return reason;
    }

    function _openAboutTab() {
        let serpDir = Caching.meanderDir ? Caching.meanderDir : "";
        if (serpDir) {
            Quickshell.execDetached(["bash", "-c", "[ -f \"$1/scripts/settings.sh\" ] && exec bash \"$1/scripts/settings.sh\" open about", "_", serpDir]);
        }
    }

    function _maybeNotify() {
        let ver = root.remoteVersion;
        if (root.state !== "available" || !ver || ver === root.lastNotifiedVersion) return;
        root.lastNotifiedVersion = ver;
        Quickshell.execDetached(["python3", "-I", root.checkScript, "--state-dir", Caching.stateDir, "--save-notified", ver]);
        SysNotif.send({
            app: I18n.t("updater.notification.app_name") || "Update",
            title: I18n.t("updater.notification.update_available_title") || "Update available",
            body: I18n.t("updater.notification.available_body", { version: ver }) || ("Meander " + ver + " is available. Run meander update to install it."),
            icon: "software-update-available",
            action: "update=" + (I18n.t("updater.notification.action_update") || "Update"),
            onAction: function(act) {
                if (act === "update") root.openTerminalUpdate();
                else root._openAboutTab();
            }
        });
    }

    function applyCheck(data) {
        if (!data || typeof data !== "object") return;
        if (data.local) root.localVersion = String(data.local);
        if (data.last_notified) root.lastNotifiedVersion = String(data.last_notified);
        root.updateAvailable = data.has_update === true;
        root.remoteVersion = root.updateAvailable ? String(data.remote || "") : "";
        root.state = root.updateAvailable ? "available" : "idle";
        root._maybeNotify();
    }

    function checkUpdate() {
        if (!root.checkScript || checkProc.running) return;
        root.isChecking = true;
        if (root.state === "idle") root.state = "checking";
        checkProc.running = true;
    }

    function openTerminalUpdate() {
        if (terminalProc.running) return;
        root.terminalMissing = false;
        terminalProc.running = true;
    }

    // Upstream's other actions, for its settings pages: one way to update here.
    function download() { root.openTerminalUpdate(); }
    function restartToUpdate() { root.openTerminalUpdate(); }
    function retry() { root.checkUpdate(); }
    function openLog() {}
    function dismissRollback() { root.rollbackDismissed = true; }

    Component.onCompleted: root.start()

    FileView {
        id: pkgVersionFileView
        path: (Caching.meanderDir ? Caching.meanderDir : "") + "/version.txt"
        onFileChanged: pkgVersionFileView.reload()
        onLoaded: {
            let content = this.text();
            if (!content) return;
            let v = content.trim();
            if (v) {
                root.packageVersion = v;
                root.syncLocalVersion();
            }
        }
    }

    FileView {
        id: versionFileView
        path: Caching.stateDir + "/version"
        onFileChanged: versionFileView.reload()
        onLoaded: {
            let content = this.text();
            if (!content) return;
            let lines = content.split("\n");
            for (let i = 0; i < lines.length; i++) {
                let line = lines[i].trim();
                if (line.indexOf("MEANDER_VERSION=") === 0) {
                    let v = line.substring("MEANDER_VERSION=".length).replace(/["']/g, "").trim();
                    if (v) {
                        root.stateVersion = v;
                        root.syncLocalVersion();
                    }
                    break;
                }
            }
        }
    }

    // Ms left of the hour since the last check, kept across shell restarts.
    Process {
        id: delayProc
        command: ["python3", "-I", root.checkScript, "--state-dir", Caching.stateDir, "--delay"]
        stdout: StdioCollector {
            onStreamFinished: {
                initialDelayTimer.interval = Math.max(1500, parseInt(this.text, 10) || 0);
                initialDelayTimer.running = true;
            }
        }
    }

    Timer {
        id: initialDelayTimer
        interval: 1500
        repeat: false
        running: false
        onTriggered: {
            root.checkUpdate();
            periodicTimer.interval = root.checkIntervalMs;
            periodicTimer.restart();
        }
    }

    Timer {
        id: periodicTimer
        interval: root.checkIntervalMs
        repeat: true
        running: false
        onTriggered: root.checkUpdate()
    }

    Process {
        id: checkProc
        running: false
        command: ["python3", "-I", root.checkScript, "--state-dir", Caching.stateDir]
        stdout: StdioCollector {
            onStreamFinished: {
                let out = this.text ? this.text.trim() : "";
                if (!out) return;
                try {
                    root.applyCheck(JSON.parse(out));
                } catch (e) { console.warn("Updater: parsing check result failed", e); }
            }
        }
        onExited: function(code, status) {
            root.isChecking = false;
            if (root.state === "checking") root.state = "idle";
        }
    }

    Process {
        id: terminalProc
        running: false
        command: ["omarchy-launch-floating-terminal-with-presentation", "meander update"]
        onExited: function(code, status) {
            if (code !== 0) root.terminalMissing = true;
        }
    }

    IpcHandler {
        target: "meander.updater"

        function check(): bool {
            root.checkUpdate();
            return true;
        }

        function download(): bool {
            root.download();
            return true;
        }

        function apply(): bool {
            root.restartToUpdate();
            return true;
        }

        function status(): string {
            return JSON.stringify({
                state: root.state,
                kind: root.kind,
                localVersion: root.localVersion,
                remoteVersion: root.remoteVersion,
                tier: root.tier,
                reasons: root.reasons,
                progress: root.progress,
                errorCode: root.errorCode,
                errorMessage: root.errorMessage,
                rolledBackFrom: root.rolledBackFrom,
                rolledBackTo: root.rolledBackTo
            });
        }
    }
}
