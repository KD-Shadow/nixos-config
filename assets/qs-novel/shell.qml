import QtQuick
import Quickshell
import qs.modules.novel

// Standalone Novel Reader window. The reader's layout is designed at
// 1000x720, so it is laid out in that virtual space and rendered at 85%.
// That shrinks every font, padding and control together instead of only
// cropping the same oversized UI.
ShellRoot {
    FloatingWindow {
        id: win
        visible: true
        title: "Novel Reader"
        implicitWidth: 850
        implicitHeight: 612
        color: "transparent"

        readonly property real uiScale: 0.85

        Item {
            id: scaledView
            anchors.top: parent.top
            anchors.left: parent.left
            width: parent.width / win.uiScale
            height: parent.height / win.uiScale
            scale: win.uiScale
            transformOrigin: Item.TopLeft

            NovelReader {
                anchors.fill: parent
                visible: true
            }
        }
    }

    // Closing the reader window should end the app, not leave Quickshell
    // running headless with its backend still alive.
    Connections {
        target: Quickshell

        function onLastWindowClosed() {
            Qt.quit()
        }
    }
}
