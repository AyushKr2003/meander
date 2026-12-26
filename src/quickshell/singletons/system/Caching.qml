pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "DirState.js" as DirState

QtObject {
    id: root

    // Meander is loaded by the Omarchy shell as a plugin, so no launcher
    // exports MEANDER_DIR / QS_DIR: both come from this file's own location
    // (src/quickshell/singletons/system/), env still wins for dev overrides.
    function _localPath(url) {
        let p = url.toString();
        if (p.startsWith("file://")) p = p.substring(7);
        return decodeURIComponent(p).replace(/\/$/, "");
    }
    readonly property string meanderDir: Quickshell.env("MEANDER_DIR") || _localPath(Qt.resolvedUrl("../../.."))
    readonly property string qsDir: Quickshell.env("QS_DIR") || (meanderDir + "/quickshell")

    readonly property string home: Quickshell.env("HOME") || ""
    readonly property string xdgRuntimeDir: Quickshell.env("XDG_RUNTIME_DIR") || ""
    readonly property string xdgConfigHome: Quickshell.env("XDG_CONFIG_HOME") || (home + "/.config")
    readonly property string xdgDataHome: Quickshell.env("XDG_DATA_HOME") || (home + "/.local/share")
    readonly property string xdgStateHome: Quickshell.env("XDG_STATE_HOME") || (home + "/.local/state")
    readonly property string xdgCacheHome: Quickshell.env("XDG_CACHE_HOME") || (home + "/.cache")
    readonly property string xdgPicturesDir: xdgUserDir("PICTURES", "Pictures")
    readonly property string xdgVideosDir: xdgUserDir("VIDEOS", "Videos")

    readonly property string configDir: Quickshell.env("QS_CONFIG_DIR") || (xdgConfigHome + "/meander")
    readonly property string dataDir: Quickshell.env("QS_DATA_DIR") || (xdgDataHome + "/meander")
    readonly property string stateDir: Quickshell.env("QS_STATE_DIR") || (xdgStateHome + "/meander")
    readonly property string cacheDir: Quickshell.env("QS_CACHE_DIR") || (xdgCacheHome + "/meander")
    readonly property string runDir: Quickshell.env("QS_RUN_DIR") || ((xdgRuntimeDir !== "" ? xdgRuntimeDir : "/tmp") + "/meander")
    readonly property string logDir: Quickshell.env("QS_LOG_DIR") || (runDir + "/logs")

    property FileView _userDirsFile: FileView {
        path: root.xdgConfigHome + "/user-dirs.dirs"
        blockLoading: true
        printErrors: false
    }

    function fileUrl(path) {
        let p = String(path || "");
        if (p === "" || /^[a-z]+:/.test(p)) return p;
        return "file://" + p.split("/").map(encodeURIComponent).join("/");
    }

    function xdgUserDir(kind, fallback) {
        let name = "XDG_" + kind + "_DIR";
        let dir = Quickshell.env(name) || "";
        if (!dir && _userDirsFile) {
            let match = (_userDirsFile.text() || "").match(new RegExp("^\\s*" + name + "\\s*=\\s*\"?([^\"\\n]*)\"?", "m"));
            if (match) dir = match[1].replace(/\$\{HOME\}|\$HOME/g, home);
        }
        dir = dir.replace(/\/+$/, "");
        return (!dir || dir === home) ? (home + "/" + fallback) : dir;
    }

    function _flushPendingDirs() {
        let batch = DirState.drain();
        if (batch.length > 0) Quickshell.execDetached(["mkdir", "-p"].concat(batch));
    }

    function _ensureDir(dirPath) {
        if (DirState.claim(dirPath)) Qt.callLater(root._flushPendingDirs);
    }

    function _ensureSubdir(base, envName, sub) {
        if (!sub || sub === "meander" || base.endsWith("/" + sub)) {
            _ensureDir(base);
            return base;
        }
        let envPath = Quickshell.env(envName + "_" + sub.toUpperCase());
        let finalPath = envPath ? envPath : (base + "/" + sub);
        _ensureDir(finalPath);
        return finalPath;
    }

    function getConfigDir(widgetName) {
        return _ensureSubdir(configDir, "QS_CONFIG", widgetName);
    }

    function getDataDir(widgetName) {
        return _ensureSubdir(dataDir, "QS_DATA", widgetName);
    }

    function getCacheDir(widgetName) {
        return _ensureSubdir(cacheDir, "QS_CACHE", widgetName);
    }

    function getStateDir(widgetName) {
        return _ensureSubdir(stateDir, "QS_STATE", widgetName);
    }

    function getRunDir(widgetName) {
        return _ensureSubdir(runDir, "QS_RUN", widgetName);
    }

    function getLogDir(widgetName) {
        return _ensureSubdir(logDir, "QS_LOG", widgetName);
    }
}
