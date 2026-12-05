import QtQuick
import Quickshell
import qs.modules.manga

// Standalone Manga Reader window.
ShellRoot {
    FloatingWindow {
        id: win
        visible: true
        title: "Manga Reader"

        // Manga UI is designed around a 600px-wide panel; scale to a comfortable window.
        readonly property real uiScale: 0.65

        implicitWidth: Math.round(900 * uiScale)
        implicitHeight: Math.round(700 * uiScale)
        color: "transparent"

        Item {
            id: scaledView
            anchors.top: parent.top
            anchors.left: parent.left
            width: parent.width / win.uiScale
            height: parent.height / win.uiScale
            scale: win.uiScale
            transformOrigin: Item.TopLeft

            MangaReader {
                id: mangaReader
                anchors.fill: parent
                visible: true
            }
        }
    }

    // Closing the window should end the app, not leave Quickshell
    // running headless with its backend still alive.
    Connections {
        target: Quickshell
        function onLastWindowClosed() {
            Qt.quit()
        }
    }
}
