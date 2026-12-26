{ inputs, pkgs, ... }:

{
  imports = [ inputs.yami.homeManagerModules.default ];

  programs.yami = {
    enable = true;
    # niri config is managed: yami writes its part into ~/.config/yami/niri
    # and connects it to ~/.config/niri/config.kdl.
    niriConfig = true;
    # keep kitty managed by our terminal module; yami can still theme apps via templates.
    kitty = false;
    # common.nix already defines the full mime map; we only swap the file manager
    # to yami-files in lite.nix to avoid conflicting definitions.
    defaultApplications = false;

    # The shell shells out to these; keep in sync with what we use on this host.
    extraPackages = with pkgs; [
      # base
      wl-clipboard
      cliphist
      grim
      brightnessctl
      playerctl
      pulseaudio
      glib
      curl
      xwayland-satellite
      sshfs
      # apps / tools yami expects
      kitty
      fastfetch
      btop
      ffmpegthumbnailer
      libarchive
      wlsunset
      (tesseract.override { enableLanguages = [ "eng" "rus" ]; })
      zbar
      # extras used by our setup
      fuzzel
      alacritty
    ];

    settings = {
      palette = "graphite";
      lang = "en";
      light = false;
    };
  };
}
