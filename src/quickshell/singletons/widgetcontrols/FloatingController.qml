pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "../../"

Item {
    id: controller

    // Meander: open / toggle / close the quick actions sidebar from the
    // keyboard (`meander quick`); it then holds the keyboard until Escape.
    signal keyOpenRequested(var screen, string tab)
    signal keyToggleRequested(var screen, string tab)
    signal keyCloseRequested()

    property var instances: []

    function registerInstance(panel) {
        if (!panel) return;
        let list = controller.instances.slice();
        if (list.indexOf(panel) === -1) {
            list.push(panel);
            controller.instances = list;
        }
    }

    function unregisterInstance(panel) {
        if (!panel) return;
        let list = controller.instances.filter(p => p && p !== panel);
        controller.instances = list;
    }

    function targetScreen(screen) {
        return Compositor.resolveTargetScreen(screen);
    }

    function instanceFor(screen) {
        let target = targetScreen(screen);
        if (!target) return null;
        for (let i = 0; i < controller.instances.length; i++) {
            let panel = controller.instances[i];
            if (panel && panel.matchesScreen(target)) return panel;
        }
        return null;
    }

    // Meander: a hotkey means the monitor in focus, not the one under the
    // pointer.
    function focusedScreen() {
        let mon = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "";
        let list = Quickshell.screens || [];
        for (let i = 0; i < list.length; i++) {
            if (list[i].name === mon) return list[i];
        }
        return targetScreen(null);
    }

    function setIndex(index, screen) {
        let panel = instanceFor(screen);
        if (panel) panel.setIndex(index);
    }

    function showTab(id, screen) {
        let panel = instanceFor(screen);
        if (panel) panel.showTab(id, 0);
    }

    function showSystemUsage(screen) {
        showTab("system", screen);
    }

    function showNotes(screen) {
        showTab("notes", screen);
    }

    function open(screen) {
        let panel = instanceFor(screen);
        if (panel) panel.openPanel();
    }

    function close(screen) {
        let closedAny = false;
        for (let i = 0; i < controller.instances.length; i++) {
            let panel = controller.instances[i];
            if (!panel) continue;
            if (!screen || panel.matchesScreen(screen)) {
                if (panel.closePanel()) closedAny = true;
            }
        }
        return closedAny;
    }

    function toggle(screen) {
        if (!controller.close(null)) controller.open(screen);
    }

    IpcHandler {
        target: "meander.floating"

        function setIndex(index: string) {
            controller.setIndex(index, null);
        }

        function showSystemUsage() {
            controller.showSystemUsage(null);
        }

        function showNotes() {
            controller.showNotes(null);
        }

        // Meander: tab is a number (0-based) or a name: draw, system, timer,
        // notes, calculator (a prefix will do); "" keeps the current tab.
        function open(tab: string) {
            let target = controller.focusedScreen();
            if (target) controller.keyOpenRequested(target, tab);
        }

        function toggle(tab: string) {
            let target = controller.focusedScreen();
            if (target) controller.keyToggleRequested(target, tab);
        }

        function close() {
            controller.keyCloseRequested();
        }

        function forceReload() {
            ShellRouter.reload();
        }
    }
}
