import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import "../../"
import "../../reusables"
import "../"

Notification {
    id: faceRoot

    fullSummary: model ? (model.summary || I18n.t("notifications.types.default.fallback_summary")) : ""
    fullBody: model ? (model.body || "") : ""

    iconArea: [
        Item {
            anchors.fill: parent

            // Meander: Omarchy's icon order (sender picture, app icon, glyph);
            // see NotifIcon. Upstream's present stands in at Christmas.
            NotifIcon {
                id: notifIcon
                anchors.fill: parent
                entry: faceRoot.model
                radius: s(5)
                glyphSize: s(22)
                fallbackGlyph: faceRoot.isChristmas ? "" : "󰋽"
                fallbackColor: faceRoot.isMaterial ? faceRoot.accentColor : faceRoot.bodyText
            }

            Text {
                anchors.centerIn: parent
                visible: !notifIcon.pictured && notifIcon.glyph === "" && faceRoot.isChristmas
                text: "\uf06b"
                font.family: ThemeBackend.iconFont
                font.pixelSize: s(20)
                color: Festive.red

                Text {
                    anchors.centerIn: parent
                    text: "\uf06b"
                    font: parent.font
                    color: Festive.gold
                    opacity: 0.35
                    scale: 1.12
                    z: -1
                }
            }
        }
    ]

    headerArea: [
        Text {
            visible: faceRoot.isChristmas
            text: "\uf2dc"
            font.family: ThemeBackend.iconFont
            font.pixelSize: s(11)
            color: Festive.gold
            RotationAnimation on rotation {
                running: faceRoot.isChristmas && faceRoot.decorActive && faceRoot.expandProgress > 0
                from: 0
                to: 360
                duration: 6000
                loops: Animation.Infinite
            }
        },
        Text {
            Layout.fillWidth: true
            horizontalAlignment: I18n.textAlignment
            text: model ? (model.displayName || model.appName || "System") : "System"
            font.family: ThemeBackend.fontFamily
            font.weight: Font.Bold
            font.pixelSize: s(11)
            color: faceRoot.bodyText
            elide: Text.ElideRight
        }
    ]
}
