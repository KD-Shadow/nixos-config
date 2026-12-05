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

        // The reader is laid out for a 1000x720 canvas; this scales the whole
        // UI down uniformly. Lower it for a smaller window/text.
        readonly property real uiScale: 0.65

        implicitWidth: Math.round(1000 * uiScale)
        implicitHeight: Math.round(720 * uiScale)
        color: "transparent"

        Item {
            id: scaledView
            anchors.top: parent.top
            anchors.left: parent.left
            width: parent.width / win.uiScale
            height: parent.height / win.uiScale
            scale: win.uiScale
            transformOrigin: Item.TopLeft

            NovelReader {
                id: novelReader
                anchors.fill: parent
                visible: true
            }
        }
    }

    // Keep the reader's fullscreen toggle and the real window state in sync,
    // whichever side changes first (button or compositor).
    Connections {
        target: novelReader

        function onFullscreenChanged() {
            if (win.fullscreen !== novelReader.fullscreen)
                win.fullscreen = novelReader.fullscreen
        }
    }

    Connections {
        target: win

        function onFullscreenChanged() {
            if (novelReader.fullscreen !== win.fullscreen)
                novelReader.fullscreen = win.fullscreen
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
