# Novel Reader for Noctalia

A lightweight novel browser and reader for Noctalia v5, featuring **Browse**, **Library**, and a distraction-free **Reader** with multiple novel sources.

Colors automatically follow your active Noctalia palette, keeping the interface consistent with your desktop theme.

Ported from a Quickshell (QML) panel to the Noctalia v5 Luau plugin system.

## Features

- **Browse** — Explore popular and latest novels, search for titles, and browse cover grids.
- **Multiple Sources** — Switch between Novel Phoenix, FreeWebNovel, Chikari, and NovelArrow directly from the panel.
- **Novel Details** — View covers, authors, status, genres, descriptions, and chapter lists.
- **Chapter Management** — Filter and sort chapters, start from the beginning, or continue reading.
- **Library** — Save novels and track your last-read chapter.
- **Reader** — Distraction-free reading with adjustable text size and paragraph-level highlighting.
- **Reading Progress** — Progress indicator and previous/next chapter navigation.
- **Automatic Theming** — Colors adapt to your active Noctalia palette.

## Panels

| Panel  | Command                                       |
| ------ | --------------------------------------------- |
| Reader | `noctalia msg panel-toggle gigi/novel:reader` |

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

Create a dedicated virtual environment:

```bash
python3 -m venv ~/.venvs/novel
```

Install the required Python packages:

```bash
~/.venvs/novel/bin/pip install --upgrade pip
~/.venvs/novel/bin/pip install curl_cffi pillow
```

Using a virtual environment keeps the plugin dependencies isolated from your system Python.

### 3. Install the plugin

Clone the repository into your Noctalia plugins directory:

```bash
git clone https://github.com/deadduck-09/Noctalia-Novel-Reader.git \
  ~/.local/share/noctalia/plugins/novel
```

**Important:** The plugin directory must be named `novel`.

If a directory already exists at this location, back it up or remove it before installing.

### 4. Enable the plugin

```bash
noctalia msg plugins enable gigi/novel
```

### 5. Configure Python

Open:

**Noctalia Settings → Plugins → Novel**

Find the Python executable setting and set it to your virtual environment's Python executable.

Get its absolute path using:

```bash
readlink -f ~/.venvs/novel/bin/python
```

Use the resulting path in your plugin settings.

For example:

```toml
[plugin_settings."gigi/novel"]
python = "/home/you/.venvs/novel/bin/python"
```

Replace `/home/you` with your actual home directory.

> Relative paths and `~` are not expanded. Always use the full absolute path.

### 6. Open the reader

```bash
noctalia msg panel-toggle gigi/novel:reader
```

Your Novel panel is now ready!

## Keyboard Shortcuts

### Reader

| Key       | Action                                    |
| --------- | ----------------------------------------- |
| `b`       | Go back to detail / list / close          |
| `j` / `k` | Move down / up through paragraphs         |
| `m`       | Highlight / unhighlight focused paragraph |
| `n` / `p` | Next / previous chapter                   |
| `l`       | Toggle library                            |
| `+` / `-` | Increase / decrease text size             |

- Paragraph navigation automatically wraps to the next or previous chapter at the ends.
- Clicking a paragraph also toggles its highlight.
- Highlights are saved per chapter in `highlights.json` inside the plugin's data directory.

### Novel Details

| Key | Action                     |
| --- | -------------------------- |
| `b` | Back to the novel list     |
| `l` | Toggle library             |
| `s` | Start from chapter 1       |
| `c` | Continue last-read chapter |
| `n` | Read the next chapter      |

## Keybindings

You can bind the Novel Reader to a keyboard shortcut using either Niri or Hyprland.

**Niri**

Add to your `config.kdl`:

```kdl
Mod+Shift+N {
    spawn "noctalia" "msg" "panel-toggle" "gigi/novel:reader";
}
```

**Hyprland (Lua)**

Add to your Hyprland Lua configuration:

```lua
hl.bind(mainMod .. " + Shift + N", hl.dsp.exec_cmd("noctalia msg panel-toggle gigi/novel:reader"))
```

Press **Super + Shift + N** to toggle the Novel Reader panel.

## Backend

The Python backend (`novel_server/`) starts automatically when needed and listens on:

```text
127.0.0.1:5151
```

It automatically shuts down after 15 minutes of inactivity.

The idle timeout can be customized using:

```text
NOVEL_IDLE_SECONDS
```

### Lightweight by Design

Resource usage is kept low intentionally:

- Backend starts on demand instead of running continuously.
- Covers are resized server-side to the requested width (240 px).
- Images are re-encoded as JPEG.
- In-memory image cache is limited to 24 entries.
- Disk cover cache is automatically trimmed to 120 files.
- FreeWebNovel chapter-list cache keeps only the 20 newest files.

## Uninstallation

Disable the plugin:

```bash
noctalia msg plugins disable gigi/novel
```

Remove the plugin files:

```bash
rm -rf ~/.local/share/noctalia/plugins/novel
```

Optionally remove the Python environment:

```bash
rm -rf ~/.venvs/novel
```

This also removes the dedicated Python dependencies installed for the plugin.

## Credits and license

This plugin is a port of the Novel Reader from [dhrruvsharma/shell](https://github.com/dhrruvsharma/shell), copyright (C) 2026 dhrruvsharma, and is distributed under the GNU General Public License, version 3 or later.

The Luau panel is a port of the upstream Quickshell/QML views. Everything under `novel_server/` is derived from `quickshell/scripts/novel_server/`.

See [LICENSE](LICENSE) for the full license text.
