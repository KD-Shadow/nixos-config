# qs-manga

A standalone manga reader for [Quickshell](https://quickshell.org), extracted
from [dhrruvsharma/shell](https://github.com/dhrruvsharma/shell) (manga module).

- Browse hot/latest manga, search by title/type.
- Keep a library and resume reading.
- Read chapters in the app window (opens as its own window, like `qs-novel`).

The reader runs as its own app window from the **Manga Reader** desktop entry.
Close the window to quit the app and its backend.

## Install

Installed by the NixOS/Home Manager configuration in
`home/sh4dow/applications/manga-reader.nix`:

```sh
sudo nixos-rebuild switch --flake ~/nixos-config
```

That installs:

- `~/.local/bin/qs-manga`, which starts Quickshell with this folder.
- `~/.local/share/qs-manga`, a live symlink to
  `~/nixos-config/assets/qs-manga`. Edit QML/Python here and relaunch; no rebuild needed.
- `manga-reader.desktop` (shown as **Manga Reader**).

Quickshell, Python, `requests`, `curl_cffi` and `ffmpeg` are provided by Nix.
The UI expects Noto Sans and a Nerd Font to be installed.

## Backend

The UI starts a small local Python server from `scripts/manga_server.py` on
`127.0.0.1:5150`. It only listens on loopback.

## Colours

Palette comes from Noctalia via `home/sh4dow/desktop/noctalia.nix`:

- template: `assets/templates/qs-manga-colors.json`
- output: `~/.local/share/qs-manga/colors/Colors.json`

The generated `Colors.json` is gitignored. If missing, the reader falls back to
its built-in dark palette.

## Your data

- Library/progress: `~/.local/share/quickshell/manga_library.json`
- Downloads/cache data: `~/.local/share/quickshell-manga`

## License

GPL-3.0-or-later. See `LICENSE`.
