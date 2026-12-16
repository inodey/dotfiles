import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Services.SystemTray
import Quickshell.Services.Pipewire
import Quickshell.Io

ShellRoot {
    Clipboard {}

    PwObjectTracker {
        objects: [Pipewire.defaultAudioSink]
    }

    IpcHandler {
        target: "bar"
        function refresh(): void { Hyprland.refreshToplevels() }
    }

    Connections {
        target: Hyprland
        function onActiveToplevelChanged() { Hyprland.refreshToplevels() }
    }

    QtObject {
        id: brightness
        property int value: -1
        property int target: -1

        function change(delta) {
            if (value < 0) return;
            target = Math.max(0, Math.min(100, target + delta));
            value = target;
            if (!setter.running) setter.exec(["ddcutil", "--noverify", "setvcp", "10", String(target)]);
        }
    }

    Process {
        running: true
        command: ["ddcutil", "getvcp", "10", "--brief"]
        stdout: StdioCollector {
            onStreamFinished: {
                const v = parseInt(text.trim().split(" ")[3]);
                if (!isNaN(v)) { brightness.value = v; brightness.target = v; }
            }
        }
    }

    Process {
        id: setter
        property string sent: ""
        onStarted: sent = command[command.length - 1]
        onExited: if (sent !== String(brightness.target)) exec(["ddcutil", "--noverify", "setvcp", "10", String(brightness.target)])
    }

    SystemClock {
        id: clock
        precision: SystemClock.Seconds
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: bar
            required property var modelData
            screen: modelData

            anchors { top: true; left: true; right: true }
            implicitHeight: 36
            color: "#1e1e2e"

            RowLayout {
                anchors.left: parent.left
                anchors.leftMargin: 8
                anchors.verticalCenter: parent.verticalCenter

                RowLayout {
                    spacing: 6

                    Repeater {
                        model: Hyprland.workspaces

                        delegate: Rectangle {
                            id: ws
                            required property HyprlandWorkspace modelData
                            property var windows: modelData.toplevels.values
                            property int shown: windows.length > 4 ? 3 : windows.length
                            visible: modelData.id > 0
                            Layout.preferredWidth: Math.max(modelData.focused ? 36 : 24, content.implicitWidth + 16)
                            Layout.preferredHeight: 22
                            radius: 11
                            color: modelData.focused ? "#89b4fa" : "#45475a"
                            Behavior on Layout.preferredWidth { NumberAnimation { duration: 150 } }

                            Row {
                                id: content
                                anchors.centerIn: parent
                                spacing: 4

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: ws.modelData.id
                                    color: ws.modelData.focused ? "#1e1e2e" : "#cdd6f4"
                                    font { family: "JetBrainsMono Nerd Font"; pixelSize: 12; bold: true }
                                }

                                Repeater {
                                    model: ws.windows.slice(0, ws.shown)

                                    delegate: Image {
                                        required property var modelData
                                        property string appId: modelData.wayland ? modelData.wayland.appId : (modelData.lastIpcObject["class"] || "")
                                        property var entry: DesktopEntries.heuristicLookup(appId)
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: 18
                                        height: 18
                                        sourceSize: Qt.size(36, 36)
                                        source: Quickshell.iconPath(entry ? entry.icon : appId, "application-x-executable")
                                    }
                                }

                                Rectangle {
                                    visible: ws.windows.length > 4
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: Math.max(16, badge.implicitWidth + 8)
                                    height: 16
                                    radius: 8
                                    color: "#e01b24"

                                    Text {
                                        id: badge
                                        anchors.centerIn: parent
                                        text: "+" + (ws.windows.length - 3)
                                        color: "#ffffff"
                                        font { family: "JetBrainsMono Nerd Font"; pixelSize: 10; bold: true }
                                    }
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                onClicked: ws.modelData.activate()
                            }
                        }
                    }
                }
            }

            Row {
                id: activeWindow
                property var toplevel: ToplevelManager.activeToplevel
                property var entry: toplevel ? DesktopEntries.heuristicLookup(toplevel.appId) : null
                property bool hidden: {
                    const ipc = Hyprland.activeToplevel ? Hyprland.activeToplevel.lastIpcObject : null;
                    return !!ipc && !!ipc.tags && ipc.tags.some(t => t.replace("*", "") === "private");
                }

                anchors.centerIn: parent
                spacing: 8
                visible: toplevel !== null

                Image {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 18
                    height: 18
                    sourceSize: Qt.size(36, 36)
                    source: activeWindow.toplevel
                        ? Quickshell.iconPath(activeWindow.entry ? activeWindow.entry.icon : activeWindow.toplevel.appId, "application-x-executable")
                        : ""
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, bar.width * 0.4)
                    elide: Text.ElideRight
                    text: activeWindow.toplevel && !activeWindow.hidden ? activeWindow.toplevel.title : ""
                    color: "#cdd6f4"
                    font { family: "JetBrainsMono Nerd Font"; pixelSize: 13 }
                }
            }

            RowLayout {
                anchors.right: parent.right
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8

                Component {
                    id: trayDelegate

                    Item {
                        id: trayItem
                        required property SystemTrayItem modelData
                        Layout.preferredWidth: 18
                        Layout.preferredHeight: 18

                        Image {
                            anchors.fill: parent
                            source: trayItem.modelData.icon
                            sourceSize: Qt.size(36, 36)
                            smooth: true
                        }

                        MouseArea {
                            anchors.fill: parent
                            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton

                            function openMenu() {
                                const pos = trayItem.mapToItem(null, 0, trayItem.height + 6);
                                trayItem.modelData.display(bar, pos.x, pos.y);
                            }

                            onClicked: mouse => {
                                const item = trayItem.modelData;
                                if (mouse.button === Qt.MiddleButton) {
                                    item.secondaryActivate();
                                } else if (mouse.button === Qt.RightButton || item.onlyMenu) {
                                    if (item.hasMenu) openMenu();
                                } else {
                                    item.activate();
                                }
                            }

                            onWheel: wheel => trayItem.modelData.scroll(wheel.angleDelta.y, false)
                        }
                    }
                }

                Repeater {
                    model: SystemTray.items.values.filter(i => i.id !== "nm-applet")
                    delegate: trayDelegate
                }

                Rectangle {
                    visible: SystemTray.items.values.some(i => i.id !== "nm-applet")
                    Layout.preferredWidth: 1
                    Layout.preferredHeight: 16
                    Layout.leftMargin: 2
                    Layout.rightMargin: 2
                    color: "#45475a"
                }

                Repeater {
                    model: SystemTray.items.values.filter(i => i.id === "nm-applet")
                    delegate: trayDelegate
                }

                Text {
                    visible: brightness.value >= 0
                    text: (brightness.value < 34 ? "󰃞" : brightness.value < 67 ? "󰃟" : "󰃠") + " " + brightness.value + "%"
                    color: "#cdd6f4"
                    font { family: "JetBrainsMono Nerd Font"; pixelSize: 13 }

                    MouseArea {
                        anchors.fill: parent
                        onWheel: wheel => brightness.change(wheel.angleDelta.y > 0 ? 5 : -5)
                    }
                }

                Text {
                    property var audio: Pipewire.defaultAudioSink ? Pipewire.defaultAudioSink.audio : null
                    property int percent: audio ? Math.round(audio.volume * 100) : 0
                    visible: audio !== null
                    text: (!audio || audio.muted ? "󰝟" : percent < 34 ? "󰕿" : percent < 67 ? "󰖀" : "󰕾") + " " + percent + "%"
                    color: audio && audio.muted ? "#6c7086" : "#cdd6f4"
                    font { family: "JetBrainsMono Nerd Font"; pixelSize: 13 }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: parent.audio.muted = !parent.audio.muted
                        onWheel: wheel => parent.audio.volume = Math.max(0, Math.min(1, Math.round(parent.audio.volume * 20 + (wheel.angleDelta.y > 0 ? 1 : -1)) / 20))
                    }
                }

                Rectangle {
                    Layout.preferredWidth: 1
                    Layout.preferredHeight: 16
                    Layout.leftMargin: 2
                    Layout.rightMargin: 2
                    color: "#45475a"
                }

                Text {
                    text: Qt.formatDateTime(clock.date, "HH:mm:ss\ndd.MM.yyyy")
                    color: "#cdd6f4"
                    lineHeight: 0.9
                    horizontalAlignment: Text.AlignRight
                    font { family: "JetBrainsMono Nerd Font"; pixelSize: 11 }
                }
            }
        }
    }
}
