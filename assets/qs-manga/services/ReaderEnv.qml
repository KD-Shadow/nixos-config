pragma Singleton
import Quickshell

// Where the manga backend lives: the launcher passes the Nix-built Python in
// QS_MANGA_PYTHON, and the server script ships next to this config.
Singleton {
    readonly property string home: Quickshell.env("HOME")
    readonly property string dataHome: Quickshell.env("XDG_DATA_HOME") || home + "/.local/share"
    readonly property string python: Quickshell.env("QS_MANGA_PYTHON") || home + "/.venv/manga/bin/python3"

    readonly property string mangaPython: python
    readonly property string animePython: python
    readonly property string novelPython: python

    readonly property string scripts: Quickshell.shellPath("scripts")
}
