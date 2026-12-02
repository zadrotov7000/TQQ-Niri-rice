import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

PanelWindow {
    id: root
    anchors.bottom: true
    margins.bottom: 96
    implicitWidth: 250
    implicitHeight: 116
    visible: root.mapped
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "tqq-language-osd"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region {}

    property var layouts: []
    property int currentIndex: -1
    property string layoutName: ""
    property string shortName: ""
    property bool mapped: false
    property bool revealed: false
    property color backgroundColor: "#151219"
    property color foregroundColor: "#f5f0f5"
    property color accentColor: "#d8a6c2"

    function codeFor(name) {
        if (/^English\b/i.test(name)) return "EN";
        if (/^Russian\b/i.test(name)) return "RU";
        if (/^Ukrainian\b/i.test(name)) return "UK";
        if (/^Danish\b/i.test(name)) return "DA";
        return name.slice(0, 3).toUpperCase();
    }

    function handleEvent(line) {
        try {
            const event = JSON.parse(line);
            if (event.KeyboardLayoutsChanged) {
                const state = event.KeyboardLayoutsChanged.keyboard_layouts;
                if (!state || !Array.isArray(state.names)) return;
                layouts = state.names;
                currentIndex = state.current_idx;
            } else if (event.KeyboardLayoutSwitched) {
                const index = event.KeyboardLayoutSwitched.idx;
                if (!Number.isInteger(index) || index < 0 || index >= layouts.length)
                    return;
                const changed = currentIndex >= 0 && currentIndex !== index;
                currentIndex = index;
                if (!changed) return;
                layoutName = layouts[index];
                shortName = codeFor(layoutName);
                hideWindow.stop();
                mapped = true;
                revealed = true;
                dismiss.restart();
                if (!palette.running) palette.running = true;
            }
        } catch (error) {
            // Ignore non-event lines and malformed messages without interrupting IPC.
        }
    }

    Component.onCompleted: {
        events.running = true;
        palette.running = true;
    }

    Process {
        id: events
        command: ["niri", "msg", "--json", "event-stream"]
        stdout: SplitParser {
            onRead: function(line) { root.handleEvent(line); }
        }
        onExited: {
            root.currentIndex = -1;
            root.layouts = [];
            reconnect.restart();
        }
    }

    Timer {
        id: reconnect
        interval: 3000
        repeat: false
        onTriggered: events.running = true
    }

    Process {
        id: palette
        command: ["cat", (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/tqq-niri-rice/colors.json"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const p = JSON.parse(text);
                    root.backgroundColor = p.surface || p.background || root.backgroundColor;
                    root.foregroundColor = p.foreground || root.foregroundColor;
                    root.accentColor = p.primary || root.accentColor;
                } catch (error) {}
            }
        }
    }

    Timer {
        id: dismiss
        interval: 1050
        repeat: false
        onTriggered: {
            root.revealed = false;
            hideWindow.restart();
        }
    }

    Timer {
        id: hideWindow
        interval: 190
        repeat: false
        onTriggered: root.mapped = false
    }

    Rectangle {
        width: parent.width - 12
        height: parent.height - 16
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.revealed ? 4 : 12
        opacity: root.revealed ? 1 : 0
        radius: 22
        color: root.backgroundColor
        border.color: root.accentColor
        border.width: 2

        Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
        Behavior on y { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

        Column {
            anchors.centerIn: parent
            width: parent.width - 24
            spacing: 5
            Text {
                width: parent.width
                text: root.shortName
                horizontalAlignment: Text.AlignHCenter
                font.pixelSize: 33
                font.bold: true
                color: root.accentColor
            }
            Text {
                width: parent.width
                text: root.layoutName
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                font.pixelSize: 13
                color: root.foregroundColor
            }
        }
    }
}
