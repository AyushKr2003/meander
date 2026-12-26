import QtQuick
import "../"
import "../reusables"

// Meander: the classic popout's month buttons, dressed like the dashboard's
// (CalendarPopup.qml) while the Christmas decorations are on.
Item {
    id: root

    property real buttonSize: 28
    property real cornerRadius: 8
    property real iconFontSize: 14
    property string buttonIcon: ""
    property string detailKind: "holly"
    property bool mirrored: false
    property int seed: 71
    property bool running: false
    property color festiveColor: Festive.green
    property bool alwaysGlow: false

    signal clicked()

    Loader {
        anchors.fill: parent
        active: Festive.decorations && root.visible
        sourceComponent: Component {
            CalendarControlChristmasGlow {
                glowColor: btn.isHoveredOrHighlighted ? Qt.tint(root.festiveColor, Qt.alpha(Festive.gold, 0.45)) : root.festiveColor
                activeGlow: root.alwaysGlow || btn.isHoveredOrHighlighted
                running: root.running
            }
        }
    }

    IconButton {
        id: btn
        anchors.fill: parent
        size: root.buttonSize
        cornerRadius: root.cornerRadius
        buttonIcon: root.buttonIcon
        iconFontSize: root.iconFontSize
        accentColor: Festive.decorations ? Qt.tint(ThemeBackend.surface0, Qt.alpha(root.festiveColor, 0.26)) : ThemeBackend.surface0
        textColor: Festive.decorations && isHoveredOrHighlighted ? Festive.gold : ThemeBackend.text
        onClicked: root.clicked()
    }

    Loader {
        anchors.fill: parent
        active: Festive.decorations && root.visible
        sourceComponent: Component {
            CalendarControlChristmasOver {
                detailKind: root.detailKind
                mirrored: root.mirrored
                accentColor: Festive.red
                seed: root.seed
                running: root.running
            }
        }
    }
}
