{config,pkgs,inputs,...}:{
  imports =[
  ./development/git.nix
  ./terminal/shell.nix
  ./development/ssh.nix
  ./desktop/fonts.nix
  ./development/nvim.nix
  ./development/herdr.nix
  ./desktop/gtk.nix
  ./system/utils.nix
  ./applications/firefox.nix
  ./applications/zed.nix
  ./applications/tldraw.nix
  ];

  home.username="sh4dow";
  home.homeDirectory="/home/sh4dow";
  home.stateVersion = "25.05";


  home.packages = with pkgs;[
      ripgrep 
      tree
      fd 
      fzf 
      herdr
      udiskie
      glib
      btop
      neovim
      bat
      rustup
      actionlint
      nodejs
      power-profiles-daemon
      lua
      luaPackages.tree-sitter-cli
      luarocks
      gcc
      mdfried
      tmux
      smassh
      eza
      ladybird
      zip 
      unzip
      (mpv.override { scripts = [ mpvScripts.mpris ]; })
      gum
      chafa
      lazygit
      libnotify
      zoxide
      ffmpeg
      (yt-dlp.overrideAttrs (old: {
        version = "2026.11.23";
        src = fetchFromGitHub {
          owner = "yt-dlp";
          repo = "yt-dlp";
          tag = "2026.11.23";
          hash = "sha256-BpxnzY9GOs9sTv/ZWAwYiiJS7VfaMtp5HHOtXDAGgc0=";
        };
      }))
      cava
      # pcmanfm
      fastfetch
      brightnessctl
      mpd
      gtk3
      gtk4
      adw-gtk3
      capitaine-cursors
      kora-icon-theme
    #neovide
      superfile
      eog
      github-cli
      zed-editor
      file
      cliamp 
      cliphist
      wl-clipboard
      wl-clip-persist
      bun
      zathura
      ghgrab
      bat
      zathuraPkgs.zathura_pdf_mupdf
    #libreoffice-stable
      tuxedo
      google-cursor
      bluez
      bluez-tools
      localsend
      surge-downloader
      jq
      opencode
      kitty
      imagemagick
      bubblewrap
      gearlever 
      inputs.helium.packages.${pkgs.stdenv.hostPlatform.system}.default
      inputs.limusic.packages.${pkgs.stdenv.hostPlatform.system}.default
      # TEMP: disable Strata package so nixos-install does not build it
      # inputs.strata.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];
  programs.home-manager.enable=true;
  #session variables
  home.sessionVariables = {
      TERMINAL = "alacritty";
      EDITOR = "nvim";
  };
  #default terminal
  xdg.terminal-exec = {
    enable = true;
    settings = {
      default = [
        "Alacritty.desktop"
      ];
    };
  };

#mime types
  xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      "text/html" = "firefox.desktop";
      "x-scheme-handler/http" = "firefox.desktop";
      "x-scheme-handler/https" = "firefox.desktop";

      # PDF
      "application/pdf" = "org.pwmt.zathura.desktop";

      # Images
      "image/png" = "org.gnome.eog.desktop";
      "image/jpeg" = "org.gnome.eog.desktop";
      "image/jpg" = "org.gnome.eog.desktop";
      "image/webp" = "org.gnome.eog.desktop";

      # Text / code
      "text/plain" = "nvim.desktop";
      "text/markdown" = "mdfried.desktop";

      # File manager
      "inode/directory" = "io.github.lgse.Strata.desktop";
      "x-scheme-handler/trash" = "io.github.lgse.Strata.desktop";

      # terminal
      "application/x-sh" = "Alacritty.desktop";
      "application/x-shellscript" = "Alacritty.desktop";

      # Video
      "video/mp4" = "mpv.desktop";
      "video/webm" = "mpv.desktop";

      # Audio
      "audio/mpeg" = "mpv.desktop";
      "audio/ogg" = "mpv.desktop";
    };
  };
}
