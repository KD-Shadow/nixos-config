{pkgs,inputs,...}:{
  imports = [
    ./greeter.nix
    inputs.umbriel.nixosModules.default
  ];

  # Gearlever patch (was previously only applied to sh4dow-nixos)
  nixpkgs.overlays = [
    (final: prev: {
      python3Packages = prev.python3Packages.override {
        overrides = pyFinal: pyPrev: {
          desktop-entry-lib = pyPrev.desktop-entry-lib.overridePythonAttrs (old: {
            postPatch = (old.postPatch or "") + ''
              substituteInPlace desktop_entry_lib/__init__.py \
                --replace-fail 'f"TryExec={self.StartupWMClass}\n"' 'f"StartupWMClass={self.StartupWMClass}\n"'
            '';
          });
        };
      };
    })
  ];

  programs.umbriel.enable = true;

# plymouth setup
    boot = {
    plymouth = {
      enable = true;
      theme = "hud_3";
      themePackages = with pkgs; [
        # By default we would install all themes
        (adi1090x-plymouth-themes.override {
          selected_themes = [ "unrap" "circle_hud" "deus_ex" "hud_3"];
        })
      ];
    };

    # Enable "Silent boot"
    consoleLogLevel = 3;
    kernelParams = [
      "quiet"
      "rd.udev.log_level=3"
      "rd.systemd.show_status=auto"
    ];

    # Hide the OS choice for bootloaders.
    # It's still possible to open the bootloader list by pressing any key
    # It will just not appear on screen unless a key is pressed
    loader.timeout = 5;
  };
# zram swap
  zramSwap = {
    enable = true;
    algorithm = "zstd";
    memoryPercent = 50;
  };
#  boot.kernelPackages = pkgs.linuxPackages_zen;
  boot.kernelPackages = pkgs.linuxPackages_cachyos;

  boot.loader = {
    systemd-boot.enable = false;
    efi.canTouchEfiVariables = false;

    limine = {
      enable = true;
      efiSupport = true;
      # Avoid efibootmgr/NVRAM changes, which can fail on fresh installs.
      efiInstallAsRemovable = true;
      maxGenerations = 10;

      style = {
        wallpapers = [
            ../assets/wallpapers/wallhaven-ex.png
        ];
      };
    };
  };

  nix.settings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];

    substituters = pkgs.lib.mkForce [
      "https://mirror.sjtu.edu.cn/nix-channels/store"
      "https://mirrors.ustc.edu.cn/nix-channels/store"
      "https://cache.nixos.org"
      "https://nyx-cache.chaotic.cx/"
      "https://noctalia.cachix.org"
    ];
    http2 = false;
    extra-trusted-public-keys = [
      "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
    ];
  };

  nixpkgs.config.allowUnfree = true;

  networking.networkmanager.enable = true;

  time.timeZone = "Asia/Kathmandu";

  # Audio
  services.pipewire = {
    enable = true;
    pulse.enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
  };

  # SSH
  services.openssh.enable = true;

  users.users.sh4dow = {
    isNormalUser = true;
    extraGroups = [
      "wheel"
      "docker"
      "networkmanager"
    ];
    shell=pkgs.fish;
  };
  xdg.portal =
    let
      strata = inputs.strata.packages.${pkgs.stdenv.hostPlatform.system}.default;
    in
    {
      enable = true;

      extraPortals = with pkgs; [
        xdg-desktop-portal-gtk
        xdg-desktop-portal-wlr
        strata.fileChooserPortal
      ];
      config =
        let
          portalBackends = {
            default = [ "gtk" ];

            "org.freedesktop.impl.portal.FileChooser" = [ "strata" "gtk" ];
            "org.freedesktop.impl.portal.ScreenCast" = [ "wlr" ];
            "org.freedesktop.impl.portal.Screenshot" = [ "wlr" ];
          };
        in
        {
          common = {
            "org.freedesktop.impl.portal.FileChooser" = [ "strata" "gtk" ];
          };
          # mango = portalBackends;
          umbriel = builtins.removeAttrs portalBackends [ "default" ];
        };
    };

  services.dbus.packages =
    let
      strata = inputs.strata.packages.${pkgs.stdenv.hostPlatform.system}.default;
    in
    [ strata.fileManagerService ];

  programs.fish.enable = true;
  services.power-profiles-daemon.enable = true;
  services.upower.enable = true;
  services.udisks2.enable = true;
  services.gvfs.enable = true;
  programs.dconf.enable = true;
  services.gnome.gnome-keyring.enable = true;
  security.pam.services.login.enableGnomeKeyring = true;
  hardware.bluetooth.enable = true;
  virtualisation.docker.enable = true;
  programs.appimage = {
    enable = true;
    binfmt = true;
    package = pkgs.appimage-run.override {
      extraPkgs = pkgs: with pkgs; [
        webkitgtk_4_1
        gcr_3
      ];
    };
  };
  hardware.graphics = {
    enable = true;
    enable32Bit = true;
  };
  environment.pathsToLink = [ "/share/wayland-sessions" "/share/xsessions" ];

# Automatic Nix garbage collection
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 14d";
  };

  # nix ld
  programs.nix-ld = {
    enable = true;
    libraries = with pkgs; [
      alsa-lib
      atk
      at-spi2-atk
      at-spi2-core
      cairo
      cups
      dbus
      expat
      mesa
      glib
      mesa
      libgbm
      gtk3
      webkitgtk_4_1
      gdk-pixbuf
      libsoup_3
      nspr
      nss
      pango
      systemd
      libX11
      libxcb
      libXcomposite
      libXdamage
      libXext
      libXfixes
      libXrandr
      libxkbcommon
    ];
  };
  environment.systemPackages = with pkgs; [
    git
    curl
    wget
    uv
    efibootmgr
    ntfs3g
    exfatprogs
    webkitgtk_4_1
    gcr_3  
    parted
    xdg-utils
   (pkgs.python3.withPackages (ps: [
      ps.numpy
      ps.onnxruntime
      ps.pillow
      ps.tomlkit 
   ]))
  ];

}
