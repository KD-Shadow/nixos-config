{ config, pkgs, inputs, ... }:

let
  ytm-rs = inputs.ytm-rs.packages.${pkgs.stdenv.hostPlatform.system}.default;
in
{
  home.packages = [ ytm-rs ];

  xdg.dataFile."ytm-rs".source =
    config.lib.file.mkOutOfStoreSymlink
      "${config.home.homeDirectory}/nixos-config/dotfiles/ytm-rs";
}
