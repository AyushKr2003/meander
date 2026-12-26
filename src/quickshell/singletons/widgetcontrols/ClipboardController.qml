pragma Singleton
import QtQuick
import "../../"

ScreenToggleController {
    id: root

    property int revision: 0

    JsonStreamProcess {
        active: true
        command: ["meander-core", "watch", "clipboard"]
        onMessage: root.revision++
    }
}
