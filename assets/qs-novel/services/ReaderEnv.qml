pragma Singleton
import Quickshell

// Where the novel backend lives: the launcher passes the Nix-built Python in
// QS_NOVEL_PYTHON, and the server scripts ship next to this config. The
// fallback keeps the old manual ~/novel-env launcher working.
Singleton {
    readonly property string home: Quickshell.env("HOME")
    readonly property string dataHome: Quickshell.env("XDG_DATA_HOME") || home + "/.local/share"
    readonly property string python: Quickshell.env("QS_NOVEL_PYTHON") || home + "/novel-env/bin/python3"

    readonly property string animePython: python
    readonly property string mangaPython: python
    readonly property string novelPython: python

    readonly property string scripts: Quickshell.shellPath("scripts")
}
