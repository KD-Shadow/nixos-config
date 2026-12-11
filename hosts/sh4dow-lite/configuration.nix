{ pkgs, ... }:

{
  imports = [
    ./hardware-configuration.nix
    ../base.nix
  ];

  boot.kernelPackages = pkgs.linuxPackages;          # stock kernel, cached
  boot.loader.systemd-boot.enable = false;
  boot.loader.efi.canTouchEfiVariables = false;
  boot.loader.limine = {
    enable = true;
    efiSupport = true;
    efiInstallAsRemovable = true;
    maxGenerations = 5;
  };

  zramSwap = {
    enable = true;
    algorithm = "zstd";
    memoryPercent = 100;
  };
  boot.kernel.sysctl."vm.swappiness" = 180;
  services.earlyoom.enable = true;

  hardware.graphics = {
    enable = true;
    extraPackages = [ pkgs.intel-media-driver ];
  };
  services.thermald.enable = true;
  services.power-profiles-daemon.enable = true;
  services.upower.enable = true;

  security.polkit.enable = true;
  programs.dconf.enable = true;
  services.getty.autologinUser = "sh4dow";
  xdg.portal = {
    enable = true;
    wlr.enable = true;
    extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
    config.common.default = [ "wlr" "gtk" ];
  };

  networking.hostName = "sh4dow-lite";
  system.stateVersion = "26.11";
}
