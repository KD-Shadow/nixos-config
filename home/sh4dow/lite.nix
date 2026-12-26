{ config, pkgs, inputs, lib, ... }:

{
  imports = [
    ./common.nix
    ./desktop/yami.nix
    ./terminal/terminals.nix
    ./applications/zapfast.nix
    ./applications/ytm-rs.nix
    # no noctalia, no umbriel, no luciole (yami provides shell + file manager)
  ];

  # Keep the same user settings/packages as the main profile (common.nix),
  # but use yami+niri instead of umbriel+noctalia.
  sh4dow.themeBackend = "noctalia";

  # common.nix points inode/directory at luciole; yami uses yami-files.
  # Force to yami-files to avoid conflicting definitions.
  xdg.mimeApps.defaultApplications = {
    "inode/directory" = lib.mkForce "yami-files.desktop";
    "x-scheme-handler/trash" = lib.mkForce "yami-files.desktop";
  };
}
