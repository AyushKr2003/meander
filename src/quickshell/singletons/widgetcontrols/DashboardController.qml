pragma Singleton
import QtQuick
import "../../"

// Meander: Settings -> General -> Calendar picks upstream's bar-attached
// dashboard (default) or the 2.4 calendar popout ("classic"). Both have
// Meander's keyboard cursor.
ScreenToggleController {
    readonly property bool classic: String((Config.getSetting("calendar", {}) || {}).style || "") === "classic"
    // Ctrl+Tab in the dashboard's keyboard cursor: Main.qml opens the next
    // popout (it owns the panel order).
    signal cycleRequested(int direction)
    // `meander keys open calendar` while the dashboard is already open.
    signal keysRequested()
}
