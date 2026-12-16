import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

PanelWindow {
    id: root

    property var entries: []
    property int panelX: 0
    property int panelY: 0

    visible: false
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    WlrLayershell.namespace: "clipboard"

    function open(x, y) {
        panelX = x;
        panelY = y;
        lister.running = true;
        visible = true;
    }

    function close() {
        visible = false;
    }

    function pick(entry) {
        close();
        runner.exec(["bash", "-c", `
            cliphist decode "$1" | wl-copy
            sleep 0.15
            case "$(hyprctl activewindow -j | jq -r .class)" in
                kitty|com.mitchellh.ghostty|org.kde.konsole|Alacritty|foot) mods="CTRL SHIFT" ;;
                *) mods="CTRL" ;;
            esac
            hyprctl dispatch "hl.dsp.send_shortcut({ mods = \\"$mods\\", key = \\"V\\" })"
        `, "_", entry.id]);
    }

    function clearAll() {
        runner.exec(["bash", "-c", "cliphist wipe; wl-copy --clear; rm -rf \"$HOME/.cache/cliphist-thumbs\""]);
        entries = [];
        close();
    }

    IpcHandler {
        target: "clipboard"
        function toggle(x: int, y: int): void { root.visible ? root.close() : root.open(x, y) }
    }

    Process {
        id: lister
        command: ["bash", "-c", `
            dir="$HOME/.cache/cliphist-thumbs"
            mkdir -p "$dir"
            cliphist list | while IFS=$'\\t' read -r id preview; do
                if [[ $preview == "[[ binary data"* ]]; then
                    f="$dir/$id"
                    [ -s "$f" ] || cliphist decode "$id" > "$f"
                    printf '%s\\timage\\t%s\\n' "$id" "$f"
                else
                    printf '%s\\ttext\\t%s\\n' "$id" "$preview"
                fi
            done
        `]
        stdout: StdioCollector {
            onStreamFinished: {
                root.entries = text.split("\n").filter(l => l.length > 0).map(l => {
                    const parts = l.split("\t");
                    return { id: parts[0], type: parts[1], text: parts.slice(2).join("\t") };
                });
            }
        }
    }

    Process { id: runner }

    MouseArea {
        anchors.fill: parent
        onClicked: root.close()
    }

    Rectangle {
        x: root.panelX
        y: root.panelY
        width: 380
        height: 460
        radius: 12
        color: "#1e1e2e"
        border.color: "#45475a"
        border.width: 1

        MouseArea { anchors.fill: parent }

        Text {
            id: heading
            anchors { top: parent.top; left: parent.left; margins: 12 }
            text: "Clipboard"
            color: "#cdd6f4"
            font { family: "JetBrainsMono Nerd Font"; pixelSize: 13; bold: true }
        }

        Rectangle {
            anchors { verticalCenter: heading.verticalCenter; right: parent.right; rightMargin: 10 }
            width: clearLabel.implicitWidth + 16
            height: 24
            radius: 8
            color: clearHover.hovered ? "#f38ba8" : "#313244"

            HoverHandler { id: clearHover }

            Text {
                id: clearLabel
                anchors.centerIn: parent
                text: "Clear all"
                color: clearHover.hovered ? "#1e1e2e" : "#f38ba8"
                font { family: "JetBrainsMono Nerd Font"; pixelSize: 12 }
            }

            MouseArea {
                anchors.fill: parent
                onClicked: root.clearAll()
            }
        }

        Text {
            anchors.centerIn: parent
            visible: root.entries.length === 0
            text: "Clipboard is empty"
            color: "#6c7086"
            font { family: "JetBrainsMono Nerd Font"; pixelSize: 13 }
        }

        ListView {
            id: list
            anchors { top: heading.bottom; left: parent.left; right: parent.right; bottom: parent.bottom; margins: 8; topMargin: 12 }
            clip: true
            spacing: 4
            model: root.entries
            boundsBehavior: Flickable.StopAtBounds

            delegate: Rectangle {
                id: row
                required property var modelData
                width: list.width
                height: modelData.type === "image" ? 110 : 32
                radius: 8
                color: hover.hovered ? "#313244" : "transparent"

                HoverHandler { id: hover }

                Image {
                    visible: row.modelData.type === "image"
                    anchors { fill: parent; margins: 8 }
                    source: visible ? "file://" + row.modelData.text : ""
                    fillMode: Image.PreserveAspectFit
                    horizontalAlignment: Image.AlignLeft
                    sourceSize.height: 200
                    asynchronous: true
                }

                Text {
                    visible: row.modelData.type === "text"
                    anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 8; rightMargin: 8 }
                    text: row.modelData.text
                    color: "#cdd6f4"
                    elide: Text.ElideRight
                    maximumLineCount: 1
                    font { family: "JetBrainsMono Nerd Font"; pixelSize: 12 }
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: root.pick(row.modelData)
                }
            }
        }
    }
}
