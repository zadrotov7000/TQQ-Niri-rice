import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.SystemTray

PanelWindow {
    id: root
    anchors { top: true; left: true; right: true }
    // Reserve the entire top strip; visual padding is internal, not layer margins.
    implicitHeight: 50
    exclusiveZone: implicitHeight
    color: "transparent"
    WlrLayershell.namespace: "tqq-bar"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    readonly property string bin: Quickshell.env("HOME") + "/.local/bin/"
    readonly property string configHome: Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config"
    readonly property var moduleOrder: ["cpu", "memory", "disk", "custom/notification", "custom/language", "network", "pulseaudio", "tray", "battery"]
    property var modules: ["custom/notification", "custom/language", "network", "pulseaudio", "tray"]
    readonly property var orderedModules: moduleOrder.filter(key => modules.indexOf(key) !== -1)
    readonly property int edgePadding: 14
    readonly property int islandSpacing: 7
    property var stats: ({cpu: 0, ram: 0, battery: -1, batteryStatus: "", disk: 0, network: "offline", signal: 0, volume: -1, muted: false, notifications: 0})
    property var workspaces: []
    property string layoutText: "Keyboard"
    property string layoutFlag: "⌨"
    readonly property string compactLayout: layoutText.replace(/\s*\([^)]*\)\s*$/, "").trim() || layoutText
    property string clockText: Qt.formatDateTime(new Date(), "HH:mm  ·  dd MMM")
    property color primary: "#d8a6c2"
    property color secondary: "#a6b5ec"
    property color tertiary: "#c5a5ef"
    property color surface: "#15151f"
    property color foreground: "#eef2ff"
    property real phase: 0
    readonly property color edge: phase < 1 ? blend(primary, secondary, phase)
        : phase < 2 ? blend(secondary, tertiary, phase - 1) : blend(tertiary, primary, phase - 2)

    function blend(a, b, t) {
        return Qt.rgba(a.r + (b.r-a.r)*t, a.g + (b.g-a.g)*t, a.b + (b.b-a.b)*t, 1);
    }
    function run(command) { Quickshell.execDetached(command); }
    function helper(name) { run([bin + name]); }
    function reloadSettings() { settings.running = false; settings.running = true; }
    function reloadPalette() { palette.running = false; palette.running = true; }
    function workspaceEvent(line) {
        try {
            const e = JSON.parse(line);
            if (e.WorkspacesChanged) {
                workspaces = e.WorkspacesChanged.workspaces.sort((a,b) => a.idx-b.idx);
            } else if (e.WorkspaceActivated) {
                const state = e.WorkspaceActivated;
                const current = workspaces.find(w => w.id === state.id);
                if (!current) return;
                workspaces = workspaces.map(w => Object.assign({}, w, {
                    is_active: w.output === current.output ? w.id === state.id : w.is_active,
                    is_focused: state.focused ? w.id === state.id : w.is_focused
                }));
            }
        } catch (error) {}
    }
    IpcHandler {
        target: "tqqBar"
        function ready(): bool { return true; }
        function reloadSettings(): void { root.reloadSettings(); }
        function reloadPalette(): void { root.reloadPalette(); }
    }
    Component.onCompleted: {
        reloadSettings();
        reloadPalette();
        telemetry.running = true;
        layoutStream.running = true;
        workspaceStream.running = true;
    }
    // A single shared animated color drives every island; no CSS reload.
    NumberAnimation on phase {
        from: 0; to: 3; duration: 18000; loops: Animation.Infinite
        running: true
    }
    Behavior on primary { ColorAnimation { duration: 450 } }
    Behavior on secondary { ColorAnimation { duration: 450 } }
    Behavior on tertiary { ColorAnimation { duration: 450 } }
    Behavior on surface { ColorAnimation { duration: 450 } }
    Behavior on foreground { ColorAnimation { duration: 450 } }

    Timer { interval: 1000; repeat: true; running: true; onTriggered: root.clockText = Qt.formatDateTime(new Date(), "HH:mm  ·  dd MMM") }
    Process {
        id: settings
        command: [root.bin + "tqq-bar-settings", "get"]
        stdout: StdioCollector { onStreamFinished: {
            try { const p = JSON.parse(text); if (Array.isArray(p["modules-right"])) root.modules = p["modules-right"]; } catch (error) {}
        } }
    }
    Process {
        id: palette
        command: ["cat", root.configHome + "/tqq-niri-rice/colors.json"]
        stdout: StdioCollector { onStreamFinished: {
            try {
                const p = JSON.parse(text);
                root.primary = p.primary || root.primary;
                root.secondary = p.secondary || root.secondary;
                root.tertiary = p.tertiary || p.primary || root.tertiary;
                root.surface = p.background || root.surface;
                root.foreground = p.foreground || root.foreground;
            } catch (error) {}
        } }
    }
    FileView {
        path: root.configHome + "/tqq-niri-rice/colors.json"
        watchChanges: true
        onFileChanged: { reload(); root.reloadPalette(); }
    }
    Process {
        id: telemetry
        command: [root.bin + "tqq-bar-stats"]
        stdout: SplitParser { onRead: function(line) { try { root.stats = JSON.parse(line); } catch (error) {} } }
        onExited: telemetryRetry.restart()
    }
    Timer { id: telemetryRetry; interval: 3000; onTriggered: telemetry.running = true }
    Process {
        id: layoutStream
        command: [root.bin + "tqq-layout"]
        stdout: SplitParser { onRead: function(line) {
            try { const p = JSON.parse(line); root.layoutFlag = p.flag || "⌨"; root.layoutText = p.name || "Keyboard"; } catch (error) {}
        } }
        onExited: layoutRetry.restart()
    }
    Timer { id: layoutRetry; interval: 3000; onTriggered: layoutStream.running = true }
    Process {
        id: workspaceStream
        command: ["niri", "msg", "--json", "event-stream"]
        stdout: SplitParser { onRead: function(line) { root.workspaceEvent(line); } }
        onExited: workspaceRetry.restart()
    }
    Timer { id: workspaceRetry; interval: 3000; onTriggered: workspaceStream.running = true }

    component Island: Rectangle {
        id: island
        property alias content: body.data
        property string hint: ""
        signal clicked(int button)
        implicitWidth: body.implicitWidth + 20
        implicitHeight: 32
        radius: 16
        color: hit.containsMouse ? Qt.lighter(root.surface, 1.3) : Qt.alpha(root.surface, 0.94)
        border.width: 2
        border.color: root.edge
        Behavior on color { ColorAnimation { duration: 120 } }
        MouseArea {
            id: hit
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: function(mouse) { island.clicked(mouse.button); }
        }
        RowLayout { id: body; anchors.centerIn: parent; spacing: 5 }
        ToolTip.visible: hit.containsMouse && hint.length > 0
        ToolTip.text: hint
        ToolTip.delay: 450
    }
    component BarText: Text {
        color: root.foreground
        font.family: "JetBrains Mono"
        font.pixelSize: 12
        font.weight: Font.DemiBold
        verticalAlignment: Text.AlignVCenter
    }
    component Gauge: Item {
        id: gauge
        property real value: 0
        implicitWidth: 26
        implicitHeight: 26
        property real smoothValue: value
        Behavior on smoothValue { NumberAnimation { duration: 350; easing.type: Easing.OutCubic } }
        onSmoothValueChanged: arc.requestPaint()
        Connections { target: root; function onPrimaryChanged() { arc.requestPaint(); } function onForegroundChanged() { arc.requestPaint(); } }
        Canvas {
            id: arc
            anchors.fill: parent
            antialiasing: true
            onPaint: {
                const ctx = getContext("2d");
                ctx.clearRect(0,0,width,height);
                ctx.lineWidth = 2.4;
                ctx.lineCap = "round";
                ctx.strokeStyle = Qt.alpha(root.foreground, 0.18);
                ctx.beginPath(); ctx.arc(width/2,height/2,width/2-2,0,Math.PI*2); ctx.stroke();
                const fraction = Math.max(0, Math.min(1, gauge.smoothValue / 100));
                if (fraction > 0) {
                    ctx.strokeStyle = root.primary;
                    ctx.beginPath(); ctx.arc(width/2,height/2,width/2-2,-Math.PI/2,-Math.PI/2 + Math.PI*2*fraction); ctx.stroke();
                }
            }
        }
        Text {
            anchors.centerIn: parent
            text: Math.round(gauge.value) + "%"
            color: root.foreground
            font.pixelSize: 8
            font.weight: Font.DemiBold
        }
    }

    Row {
        id: leftGroup
        anchors.left: parent.left
        anchors.leftMargin: root.edgePadding
        anchors.verticalCenter: parent.verticalCenter
        spacing: root.islandSpacing
        Island {
            hint: "Applications"
            onClicked: root.helper("tqq-launcher")
            content: BarText { text: "\uf002"; font.family: "FontAwesome"; font.pixelSize: 16 }
        }
        Island {
            visible: root.workspaces.length > 0
            content: Repeater {
                model: root.workspaces.filter(w => !root.screen || !w.output || w.output === root.screen.name)
                delegate: Rectangle {
                    required property var modelData
                    implicitWidth: 22; implicitHeight: 22
                    radius: 11
                    color: modelData.is_focused ? Qt.alpha(root.primary, 0.30) : "transparent"
                    BarText { anchors.centerIn: parent; text: modelData.is_active ? "●" : "○"; opacity: modelData.is_active ? 1 : 0.6 }
                    MouseArea { anchors.fill: parent; onClicked: root.run(["niri","msg","action","focus-workspace",String(modelData.idx)]) }
                }
            }
        }
    }
    Island {
        id: clockIsland
        anchors.verticalCenter: parent.verticalCenter
        // Keep the clock centered when possible, but never overlap either group.
        readonly property real minX: leftGroup.x + leftGroup.width + root.islandSpacing
        readonly property real maxX: rightGroup.x - root.islandSpacing - width
        x: Math.max(minX, Math.min((parent.width - width) / 2, maxX))
        visible: maxX >= minX
        hint: "Control Center"
        onClicked: root.helper("tqq-dashboard")
        content: BarText { text: "◷  " + root.clockText }
    }
    Row {
        id: rightGroup
        anchors.right: parent.right
        anchors.rightMargin: root.edgePadding
        anchors.verticalCenter: parent.verticalCenter
        spacing: root.islandSpacing
        Repeater {
            model: root.orderedModules
            delegate: Loader {
                required property string modelData
                active: modelData !== "battery" || root.stats.battery >= 0
                visible: active && item !== null && (modelData !== "tray" || SystemTray.items.values.length > 0)
                sourceComponent: {
                    switch (modelData) {
                    case "custom/notification": return notifications;
                    case "custom/language": return language;
                    case "network": return network;
                    case "pulseaudio": return volume;
                    case "tray": return tray;
                    case "cpu": return cpuGauge;
                    case "memory": return ramGauge;
                    case "battery": return battery;
                    case "disk": return disk;
                    default: return null;
                    }
                }
            }
        }
    }
    Component { id: notifications; Island {
        hint: "Notifications: left history / right Do Not Disturb"
        onClicked: function(button) { root.run(button === Qt.RightButton ? ["dunstctl","set-paused","toggle"] : ["dunstctl","history-pop"]); }
        content: BarText { text: "\uf0f3  " + root.stats.notifications; font.family: "FontAwesome" }
    } }
    Component { id: language; Island {
        hint: root.layoutText + " · Click to switch layout"
        onClicked: root.run(["niri","msg","action","switch-layout","next"])
        content: [
            Text { text: root.layoutFlag; font.family: "Noto Color Emoji"; font.pixelSize: 15 },
            BarText { text: root.compactLayout; elide: Text.ElideRight; Layout.maximumWidth: 90 }
        ]
    } }
    Component { id: network; Island {
        hint: "Network"
        onClicked: root.helper("tqq-wifi")
        content: [
            BarText { font.family: "FontAwesome"; text: root.stats.network === "wifi" ? "\uf1eb" : root.stats.network === "lan" ? "\uf0ac" : "\uf071" },
            BarText { text: root.stats.network === "wifi" ? root.stats.signal + "%" : root.stats.network === "lan" ? "LAN" : "offline" }
        ]
    } }
    Component { id: volume; Island {
        hint: "Volume: left mixer / right mute"
        onClicked: function(button) { root.run(button === Qt.RightButton ? ["wpctl","set-mute","@DEFAULT_AUDIO_SINK@","toggle"] : ["pavucontrol"]); }
        content: [
            BarText { font.family: "FontAwesome"; text: root.stats.muted ? "\uf026" : "\uf028" },
            BarText { text: root.stats.muted ? "muted" : root.stats.volume < 0 ? "—" : root.stats.volume + "%" }
        ]
    } }
    Component { id: cpuGauge; Island {
        hint: "CPU usage"
        content: [BarText { text: "CPU"; font.pixelSize: 9 }, Gauge { value: root.stats.cpu }]
    } }
    Component { id: ramGauge; Island {
        hint: "RAM usage"
        content: [BarText { text: "RAM"; font.pixelSize: 9 }, Gauge { value: root.stats.ram }]
    } }
    Component { id: battery; Island {
        hint: "Battery " + root.stats.batteryStatus
        content: [BarText { text: root.stats.batteryStatus === "Charging" ? "BAT+" : "BAT"; font.pixelSize: 10 }, Gauge { value: root.stats.battery }]
    } }
    Component { id: disk; Island {
        hint: "Root filesystem"
        content: [BarText { text: "DISK"; font.pixelSize: 10 }, Gauge { value: root.stats.disk }]
    } }
    Component { id: tray; Island {
        visible: SystemTray.items.values.length > 0
        content: Repeater {
            model: SystemTray.items
            delegate: Item {
                id: entry
                required property var modelData
                implicitWidth: 19; implicitHeight: 22
                Image { anchors.centerIn: parent; width: 17; height: 17; source: entry.modelData.icon; fillMode: Image.PreserveAspectFit }
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    onClicked: function(mouse) {
                        if ((mouse.button === Qt.RightButton || entry.modelData.onlyMenu) && entry.modelData.hasMenu) {
                            const pos = entry.mapToItem(null, 0, entry.height);
                            entry.modelData.display(root, Math.round(pos.x), Math.round(pos.y));
                        } else if (mouse.button === Qt.MiddleButton) entry.modelData.secondaryActivate();
                        else entry.modelData.activate();
                    }
                }
            }
        }
    } }
}
