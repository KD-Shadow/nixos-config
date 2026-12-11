{ pkgs, lib, ... }:

let
# wall switcher
  wallpaperSwitcher = pkgs.writeShellApplication {
    name = "wallpaper-switcher";
    runtimeInputs = with pkgs; [ coreutils findutils fuzzel sway ];
    text = ''
      set -euo pipefail

      wall_dir="''${WALLPAPER_DIR:-$HOME/nixos-config/assets/wallpapers}"
      state_dir="''${XDG_STATE_HOME:-$HOME/.local/state}"
      state_file="$state_dir/wallpaper"

      list_walls() {
        find "$wall_dir" -maxdepth 1 -type f \
          \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \) \
          -printf '%f\n' | sort
      }

      apply_wall() {
        local img="$1"
        [ -f "$img" ] || return 0
        swaymsg "output * bg \"$img\" fill" >/dev/null
        mkdir -p "$state_dir"
        basename "$img" > "$state_file"
      }

      case "''${1:-pick}" in
        --restore)
          if [ -r "$state_file" ]; then
            read -r saved < "$state_file" || true
            if [ -n "''${saved:-}" ]; then
              apply_wall "$wall_dir/$saved"
            fi
          fi
          ;;
        --list)
          list_walls
          ;;
        *)
          choice="$(list_walls | fuzzel --dmenu --prompt 'wallpaper › ' --placeholder 'search wallpapers')" || exit 0
          [ -n "$choice" ] || exit 0
          apply_wall "$wall_dir/$choice"
          ;;
      esac
    '';
  };
in
{
  imports = [
    ./development/git.nix
    ./development/nvim.nix
    ./terminal/shell.nix
    ./desktop/fonts.nix
    ./desktop/matte-theme.nix
    ./applications/firefox.nix
    ./applications/zed.nix
    ./applications/ytm-rs.nix
  ];

  home.username = "sh4dow";
  home.homeDirectory = "/home/sh4dow";
  home.stateVersion = "25.05";

  programs.home-manager.enable = true;

  home.sessionVariables = {
    EDITOR = "nvim";
    TERMINAL = "alacritty";
    # lite host uses the generated "matte" colorscheme instead of matugen
    NVIM_MATTE = "1";
    # shell.nix auto-launches herdr in every interactive shell; skip that on
    # the lite host (herdr is not part of this package set).
    HERDR_ENV = "1";
  };

  home.packages = with pkgs; [
    wallpaperSwitcher
    nodejs
    bun
    gcc
    ripgrep
    fd
    fzf
    lazygit
    unzip
    wl-clipboard
    brightnessctl
    fuzzel
    neovim
    rustc
    cargo
    rust-analyzer
    python3
    basedpyright
    ruff
  ];

  programs.alacritty = {
    enable = true;

    settings = {
      general = {
        live_config_reload = true;
      };

      env = {
        TERM = "alacritty";
        WINIT_X11_SCALE_FACTOR = "1.0";
      };

      cursor = {
        blink_interval = 550;
        unfocused_hollow = false;
        thickness = 0.15;
        style = {
          blinking = "On";
          shape = "Block";
        };
      };

      selection.save_to_clipboard = true;

      window = {
        decorations = "none";
        dynamic_title = true;
        opacity = 1.0;
        padding = {
          x = 15;
          y = 15;
        };
        dynamic_padding = true;
        resize_increments = true;
      };

      scrolling = {
        history = 10000;
        multiplier = 3;
      };

      font = {
        size = 9;
        builtin_box_drawing = true;
        normal.family = "JetBrainsMono Nerd Font";
      };
    };
  };

  programs.kitty = {
    enable = true;

    font = {
      name = "Maple Mono NF";
      size = 9;
    };

    settings = {
      cursor_shape = "block";
      cursor_trail = 3;
      sync_to_monitor = "yes";
      repaint_delay = 8;
      input_delay = 0;
      cursor_blink_interval = "0.5";
      cursor_stop_blinking_after = 15;
      scrollback_lines = 2000;
      copy_on_select = "yes";
      mouse_hide_wait = 0;
      select_by_word_characters = "@-./_~?&=%+#a";
      enable_audio_bell = "no";
      bell_on_tab = "🔔 ";
      remember_window_size = "no";
      window_border_width = "1pt";
      draw_minimal_borders = "yes";
      window_padding_width = 15;
      inactive_text_alpha = 0.6;
      hide_window_decorations = "yes";
      confirm_os_window_close = 0;
      tab_bar_style = "powerline";
    };
  };

  wayland.windowManager.sway = {
    enable = true;
    wrapperFeatures.gtk = true;
    config = {
      modifier = "Mod4";
      terminal = "alacritty";
      menu = "fuzzel";
      bars = [ ];

      output."*".bg = "${../../assets/wallpapers/wallhaven-ex.png} fill";

      input."type:keyboard" = {
        xkb_options = "caps:escape";
        repeat_rate = "25";
        repeat_delay = "600";
      };
      input."type:touchpad" = {
        tap = "enabled";
        natural_scroll = "enabled";
      };

      gaps.inner = 4;
      window = {
        border = 1;
        titlebar = false;
      };

      keybindings =
        {
          "Mod4+Return" = "exec alacritty";
          "Mod4+Shift+Return" = "exec kitty";
          "Mod4+Space" = "exec fuzzel";
          "Mod4+w" = "exec ${wallpaperSwitcher}/bin/wallpaper-switcher";
          "Mod4+b" = "exec firefox";
          "Mod4+m" = "exec ytm-rs";
          "Mod4+q" = "kill";
          "Mod4+Shift+r" = "reload";

          "Mod1+h" = "focus left";
          "Mod1+j" = "focus down";
          "Mod1+k" = "focus up";
          "Mod1+l" = "focus right";

          "Mod4+Shift+h" = "move left";
          "Mod4+Shift+j" = "move down";
          "Mod4+Shift+k" = "move up";
          "Mod4+Shift+l" = "move right";

          "Mod1+f" = "fullscreen toggle";
          "Mod1+a" = "floating toggle";

          "XF86AudioRaiseVolume" = "exec wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%+";
          "XF86AudioLowerVolume" = "exec wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-";
          "XF86AudioMute" = "exec wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle";
          "XF86AudioMicMute" = "exec wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle";

          "XF86MonBrightnessUp" = "exec brightnessctl set 10%+";
          "XF86MonBrightnessDown" = "exec brightnessctl set 10%-";

          "Mod4+Mod1+Ctrl+p" = "exec systemctl poweroff";
          "Mod4+Mod1+Ctrl+r" = "exec systemctl reboot";
        }
        // lib.listToAttrs (
          lib.concatMap
            (n: [
              {
                name = "Mod4+${toString n}";
                value = "workspace number ${toString n}";
              }
              {
                name = "Ctrl+Mod4+${toString n}";
                value = "move container to workspace number ${toString n}";
              }
            ])
            (lib.range 1 9)
        );
    };

    # Re-apply the wallpaper chosen with Mod4+w on every sway (re)load.
    extraConfig = ''
      exec_always ${wallpaperSwitcher}/bin/wallpaper-switcher --restore
    '';
  };

  programs.fish.loginShellInit = "if test (tty) = /dev/tty1; exec sway; end";

  programs.fuzzel.enable = true;

  programs.firefox.profiles.sh4dow.settings = {
    "browser.tabs.unloadOnLowMemory" = true;
    "media.ffmpeg.vaapi.enabled" = true;
    "browser.sessionstore.interval" = 60000;
    "extensions.pocket.enabled" = false;
  };

  programs.zed-editor.userSettings = {
    inlay_hints.enabled = lib.mkForce false;
    git.inline_blame.enabled = lib.mkForce false;
    minimap.show = lib.mkForce "never";
    show_completions_on_input = lib.mkForce true;
  };
}
