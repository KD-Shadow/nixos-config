{ pkgs, ... }:

{
  imports = [
    ./hardware-configuration.nix
    ./desktop.nix
  ];

  networking.hostName = "sh4dow-lite";
  system.stateVersion = "26.11";
}
