{ config, pkgs, inputs, ... }:

let
  ytm-rs = inputs.ytm-rs.packages.${pkgs.stdenv.hostPlatform.system}.default;

  ytm-rs-focus = pkgs.writeShellApplication {
    name = "ytm-rs-focus";
    runtimeInputs = with pkgs; [
      coreutils
      gawk
      gnugrep
      pipewire
      procps
      systemd
    ];
    text = builtins.readFile ./ytm-rs-focus.sh;
  };
in
{
  home.packages = [ ytm-rs ytm-rs-focus ];

  xdg.dataFile."ytm-rs".source =
    config.lib.file.mkOutOfStoreSymlink
      "${config.home.homeDirectory}/nixos-config/dotfiles/ytm-rs";

  systemd.user.services.ytm-rs-focus = {
    Unit = {
      Description = "Pause ytm-rs while other applications are playing audio";
      After = [ "pipewire.service" "wireplumber.service" ];
    };
    Service = {
      ExecStart = "${ytm-rs-focus}/bin/ytm-rs-focus";
      Restart = "always";
      RestartSec = 3;
      Environment = [
        "PAUSE_DELAY=2"
        "RESUME_DELAY=2"
        "POLL_INTERVAL=1"
      ];
    };
    Install.WantedBy = [ "default.target" ];
  };
}
