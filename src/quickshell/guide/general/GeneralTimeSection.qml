import QtQuick
import QtQuick.Layouts
import "../../"
import "../../reusables"
import "../../reusables/guide"

SettingsBlob {
    id: section
    required property var tab
    readonly property var rootObj: tab.rootObj

    property string timeFormat: "HH:mm:ss"
    // Meander: "dashboard" (upstream's, default) or "classic" (2.4 popout).
    property string calendarStyle: "dashboard"

    function load() {
        let bs = Config.getSetting("bar", {});
        section.timeFormat = bs && bs.time && bs.time.format !== undefined ? bs.time.format : "HH:mm:ss";
        let cs = Config.getSetting("calendar", {}) || {};
        section.calendarStyle = cs.style === "classic" ? "classic" : "dashboard";
    }

    function save(fmt) {
        section.timeFormat = fmt;
        let current = Config.getSetting("bar", {});
        if (!current.time) current.time = {};
        current.time.format = fmt;
        Config.setSetting("bar", current);
    }

    function saveCalendarStyle(style) {
        section.calendarStyle = style;
        let current = Config.getSetting("calendar", {}) || {};
        current.style = style;
        Config.setSetting("calendar", current);
    }

    Component.onCompleted: load()

    Connections {
        target: Config
        function onSettingsLoaded() { section.load(); }
    }

    SettingsRow {
        rootObj: section.tab.rootObj
        settingId: "general_time_format"
        searchKeywords: "time format clock 12h 24h am pm seconds hour minutes pattern"
        icon: "󰅐"
        title: I18n.t("guide.bar.time.title", "Time format")
        description: I18n.t("guide.bar.time.desc", "Format pattern (e.g. HH:mm:ss)")

        Input {
            Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
            implicitWidth: rootObj.s(140)
            implicitHeight: rootObj.s(32)
            text: section.timeFormat
            placeholderText: "HH:mm:ss"
            baseColor: ThemeBackend.surface0
            accentColor: ThemeBackend.mauve
            textColor: ThemeBackend.text
            subTextColor: ThemeBackend.subtext0
            borderColor: Qt.alpha(ThemeBackend.surface2, 0.6)
            cornerRadius: ThemeBackend.borderRadius
            fontPixelSize: rootObj.s(11)
            onTextEdited: function(newText) { section.save(newText); }
            onAccepted: function(finalText) { section.save(finalText); }
        }
    }

    // Meander: upstream 2.5 replaced the calendar popout with the bar-attached
    // dashboard; the classic popout stays as an option.
    SettingsRow {
        rootObj: section.tab.rootObj
        icon: "󰸗"
        title: I18n.t("guide.general.calendar_style.title", "Calendar")
        description: I18n.t("guide.general.calendar_style.desc", "Dashboard attached to the bar, or the classic calendar popout")

        Dropdown {
            Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
            implicitWidth: rootObj.s(160)
            implicitHeight: rootObj.s(32)
            options: [
                I18n.t("guide.general.calendar_style.dashboard", "Dashboard"),
                I18n.t("guide.general.calendar_style.classic", "Classic popout")
            ]
            currentIndex: section.calendarStyle === "classic" ? 1 : 0
            accentColor: ThemeBackend.mauve
            baseColor: ThemeBackend.surface0
            hoverColor: ThemeBackend.surface1
            dropdownColor: ThemeBackend.surface0
            borderColor: Qt.alpha(ThemeBackend.surface2, 0.6)
            textColor: ThemeBackend.text
            activeTextColor: ThemeBackend.crust
            fontPixelSize: rootObj.s(11)
            onValueChanged: function(index, value) {
                section.saveCalendarStyle(index === 1 ? "classic" : "dashboard");
            }
        }
    }
}
