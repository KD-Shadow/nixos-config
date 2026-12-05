# qs-novel

A standalone novel reader for [Quickshell](https://quickshell.org), extracted
from [dhrruvsharma/shell](https://github.com/dhrruvsharma/shell).

- Browse trending and latest novels, search by title, genre and status.
- Keep a library and resume from your last read chapter.
- Read in the window, hide the header for distraction-free reading, or toggle
  real fullscreen.
- Switch between the Novel Phoenix, FreeWebNovel, Chikari and NovelArrow
  providers.
- Download chapters and mark favourites.

The reader runs as its own app window from the **Novel Reader** desktop entry.
There is no IPC layer and no panel to toggle; close the window to quit the app
and its backend.

## Install

This copy is installed by the NixOS/Home Manager configuration in
`home/sh4dow/applications/novel-reader.nix`:

```sh
sudo nixos-rebuild switch --flake ~/nixos-config
```

That installs:

- `~/.local/bin/qs-novel`, which starts Quickshell with this folder.
- `~/.local/share/qs-novel`, a live symlink to
  `~/nixos-config/assets/qs-novel`. Edit the QML or Python here and relaunch;
  no rebuild is needed.
- `~/.local/share/icons/hicolor/scalable/apps/qs-novel.svg`.
- `novel-reader.desktop`, shown as **Novel Reader** in application launchers.

Quickshell, Python, `requests`, `curl_cffi` and `Pillow` are provided by Nix.
The UI expects Noto Sans / Noto Serif and a Nerd Font to be installed.

## Backend

The UI starts a small local Python server from `scripts/novel_server` on
`127.0.0.1:5151`. It only listens on loopback, restarts if it exits, and quits
when Quickshell goes away so it cannot leave a stale process holding the port.

## Colours

The palette comes from Noctalia. The user template is declared in
`home/sh4dow/desktop/noctalia.nix`:

```nix
qs-novel = {
  input_path = "${config.home.homeDirectory}/nixos-config/assets/templates/qs-novel-colors.json";
  output_path = "${config.home.homeDirectory}/.local/share/qs-novel/colors/Colors.json";
};
```

`assets/templates/qs-novel-colors.json` maps every Material You role used by
`colors/Colors.qml`. Noctalia renders it whenever the theme changes, and the
reader watches `colors/Colors.json` and reloads immediately. That generated file
is gitignored. If it is missing, the reader falls back to its built-in dark
purple palette.

## Your data

- Library and reading progress: `~/.local/share/quickshell/new_novel_library.json`
- Favourites and downloads: `~/.local/share/quickshell-novel`
- Chapter cache: `~/.cache/quickshell-novel`

These are the same paths the full rice uses, so moving between the two keeps
your library.

## License

GPL-3.0-or-later, the same as the rice it comes from. See `LICENSE`.
