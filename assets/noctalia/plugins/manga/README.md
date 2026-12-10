# Manga Reader for Noctalia

A lightweight manga and manhwa reader built as a native Noctalia v5 plugin, ported from a Quickshell (QML) implementation.

Browse, manage your library, and read manga without leaving your desktop. The interface automatically follows your Noctalia color palette.

## Features

- **Browse** — Explore popular and latest manga, search for series, and browse cover grids.
- **Library** — Save your favorite series and track your last-read chapter.
- **Reader** — Read manga with right-to-left pagination or manhwa using a continuous vertical layout.
- **Zoom & Fit** — Adjust zoom levels and switch between width and page fitting.
- **Downloads** — Save individual pages directly to your Downloads folder.
- **Automatic Theming** — Colors adapt to your current Noctalia theme.
- **Lightweight Backend** — Python backend starts when needed and automatically shuts down after 15 minutes of inactivity.

## Requirements

- Noctalia v5 (Plugin API 43 or newer)
- Python 3
- Git

## Installation

### 1. Install dependencies

On Arch Linux:

```bash
sudo pacman -S --needed git python
```

### 2. Set up the Python environment

Create a dedicated virtual environment for the plugin:

```bash
python3 -m venv ~/.venvs/manga
```

Install the required packages:

```bash
~/.venvs/manga/bin/pip install --upgrade pip
~/.venvs/manga/bin/pip install curl_cffi pillow
```

**Why a virtual environment?**

It keeps the plugin's Python dependencies isolated from your system Python, avoiding conflicts with Arch Linux's package manager.

### 3. Install the plugin

Clone the repository directly into your Noctalia plugins directory:

```bash
git clone https://github.com/deadduck-09/noctalia-manga-plugin.git \
  ~/.local/share/noctalia/plugins/manga
```

**Important:** The plugin directory must be named `manga`.

If you already have a directory at this location, back it up or remove it before installing.

### 4. Enable the plugin

```bash
noctalia msg plugins enable gigi/manga
```

### 5. Configure Python

Open:

**Noctalia Settings → Plugins → Manga**

Find the Python executable setting and set it to your virtual environment's Python executable.

Get its absolute path using:

```bash
readlink -f ~/.venvs/manga/bin/python
```

Copy the resulting path into the plugin setting.

> Relative paths and `~` are not expanded. Use the complete absolute path.

### 6. Open the reader

Run:

```bash
noctalia msg panel-toggle gigi/manga:reader
```

That's it! The Manga panel should now be available.

## Keyboard Shortcuts

| Key            | Action                        |
| -------------- | ----------------------------- |
| `b`            | Go back / close panel         |
| `l`            | Add current series to library |
| `s`            | Start from first chapter      |
| `c`            | Continue reading              |
| `j` / `k`      | Navigate pages                |
| `d`            | Download current page         |
| `f`            | Toggle Width / Page fit       |
| `h`            | Hide / show toolbar           |
| `Ctrl + +`     | Zoom in                       |
| `Ctrl + -`     | Zoom out                      |
| `Ctrl + 0`     | Reset zoom                    |
| `Ctrl + ← / →` | Pan horizontally              |

For right-to-left manga, `j` advances forward and `k` goes backward.

For other reading modes, navigation follows the normal left-to-right direction.

## Mouse & Touchpad

- Scroll to move through pages.
- Click a page to advance.
- Use the mouse wheel or touchpad for vertical scrolling at any zoom level.
- Horizontal panning when zoomed in is handled through keyboard shortcuts.

## Reading Modes

The reader automatically selects a layout based on the series type.

| Type   | Layout                        |
| ------ | ----------------------------- |
| Manga  | Paginated, right-to-left      |
| Manhwa | Continuous vertical scrolling |
| Other  | Paginated, left-to-right      |

**Paginated Reader**

- Right-to-left navigation for manga.
- Width and Page fit modes.
- Adjustable zoom.
- Page progress indicator.

**Vertical Reader**

- Continuous scrolling for manhwa.
- Automatically loads additional pages as you approach the bottom.
- Loads pages in bounded batches to keep memory usage under control.

## Downloads & Storage

Downloaded pages are saved to:

```text
~/Downloads/Manga/<title>/
```

The reader also maintains a small local cache.

| Resource                | Limit          |
| ----------------------- | -------------- |
| Cover images            | 240 px         |
| Reader pages            | 1200 px        |
| Paginated reader cache  | ~7 pages       |
| Vertical reader batch   | Up to 12 pages |
| Automatic cache pruning | ~80 files      |

Images are resized and converted to JPEG before being stored.

## Lightweight by Design

The plugin is designed to keep resource usage low.

- Python backend starts only when the plugin is first used.
- Backend automatically exits after 15 minutes of inactivity.
- No backend activity while the reader is closed.
- Images are resized before reaching disk.
- Reader pages are loaded incrementally.
- Only visible cards and pages are created as UI elements.

The backend idle timeout can be customized using:

```text
MANGA_IDLE_SECONDS
```

## Keybindings

You can bind the Manga Reader to a keyboard shortcut using either Niri or Hyprland.

**Niri**

Add to your `config.kdl`:

```kdl
Mod+Shift+M {
    spawn "noctalia" "msg" "panel-toggle" "gigi/manga:reader";
}
```

**Hyprland (Lua)**

Add to your Hyprland Lua configuration:

```lua
hl.bind(mainMod .. " + Shift + M", hl.dsp.exec_cmd("noctalia msg panel-toggle gigi/manga:reader"))
```

Press **Super + Shift + M** to toggle the Manga Reader panel.

You can also pin the panel to the left edge through:

**Noctalia Settings → Plugins → Manga → Position**

## Uninstallation

Disable the plugin:

```bash
noctalia msg plugins disable gigi/manga
```

Remove its files:

```bash
rm -rf ~/.local/share/noctalia/plugins/manga
```

Optionally remove the Python environment:

```bash
rm -rf ~/.venvs/manga
```

This removes the plugin and its dedicated Python dependencies.

---

## Credits and license

This plugin is a port of the Manga Reader from [dhrruvsharma/shell](https://github.com/dhrruvsharma/shell), copyright (C) 2026 dhrruvsharma, and is distributed under the GNU General Public License, version 3 or later.

The Luau panel is a port of the upstream Quickshell/QML views. `manga_server.py` is adapted from `quickshell/scripts/manga_server.py`.

See [LICENSE](LICENSE) for the full license text.
