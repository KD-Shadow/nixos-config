{ config, pkgs, inputs, ... }:

let
  tubetui = inputs.tubetui.packages.${pkgs.stdenv.hostPlatform.system}.default;
in
{
  home.packages = [ tubetui ];

  xdg.configFile."tubetui/config.toml".source =
    config.lib.file.mkOutOfStoreSymlink
      "${config.home.homeDirectory}/nixos-config/dotfiles/tubetui/config.toml";
}
