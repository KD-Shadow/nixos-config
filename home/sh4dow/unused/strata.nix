{ config, inputs, lib, pkgs, ... }:
let
  strata = inputs.strata.packages.${pkgs.stdenv.hostPlatform.system}.default;
in
{
  xdg.configFile."strata/settings.toml".source =
    config.lib.file.mkOutOfStoreSymlink
      "${config.home.homeDirectory}/nixos-config/dotfiles/strata/settings.toml";

  home.activation.strataThemesDir = lib.mkBefore ''
    mkdir -p "$HOME/.config/strata/themes"
  '';

  services.udiskie = {
    enable = true;
    settings = {
      program_options = {
        event_hook = [
          (lib.getExe strata)
          "--udiskie-hook"
          "{event}"
          "{id_usage}"
          "{device_file}"
          "{id_uuid}"
        ];
        password_prompt = false;
      };
      device_config = [
        {
          is_luks = true;
          automount = false;
        }
      ];
    };
  };
}
