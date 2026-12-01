{ ... }:

{
  imports = [
    ./hardware-configuration.nix
    ../common.nix
  ];

  networking.hostName = "sh4dow-umbriel";
  system.stateVersion = "26.11";
}
