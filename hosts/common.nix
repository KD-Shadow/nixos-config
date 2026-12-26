{pkgs,inputs,...}:{
  imports = [
    ./base.nix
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

          # Upstream tests can time out intermittently under the Nix sandbox.
          httplib2 = pyPrev.httplib2.overridePythonAttrs (old: {
            doCheck = false;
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

  # Hosts that import this full desktop stack need the docker group.
  users.users.sh4dow.extraGroups = [ "docker" ];

  xdg.portal =
    let
      luciole = inputs.luciole.packages.${pkgs.stdenv.hostPlatform.system}.default;
    in
    {
      enable = true;

      extraPortals = with pkgs; [
        xdg-desktop-portal-gtk
        xdg-desktop-portal-wlr
        luciole
      ];
      config =
        let
          portalBackends = {
            default = [ "gtk" ];

            "org.freedesktop.impl.portal.FileChooser" = [ "luciole" "gtk" ];
            "org.freedesktop.impl.portal.ScreenCast" = [ "wlr" ];
            "org.freedesktop.impl.portal.Screenshot" = [ "wlr" ];
          };
        in
        {
          common = {
            "org.freedesktop.impl.portal.FileChooser" = [ "luciole" "gtk" ];
          };
          # mango = portalBackends;
          umbriel = builtins.removeAttrs portalBackends [ "default" ];
        };
    };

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
        gtk3
        libsoup_3
        glib
        openssl
        sqlite
        zlib
        stdenv.cc.cc.lib
        libsecret
        libGL
        libdrm
        libgbm
      ];
    };
  };
  hardware.graphics = {
    enable = true;
    enable32Bit = true;
  };
  environment.pathsToLink = [ "/share/wayland-sessions" "/share/xsessions" ];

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
      curl
      dbus
      expat
      fontconfig
      freetype
      gdk-pixbuf
      glib
      gtk3
      icu
      libappindicator-gtk3
      libdrm
      libgbm
      libGL
      libnotify
      libpulseaudio
      libsecret
      libsoup_3
      libuuid
      libva
      libxkbcommon
      libxkbfile
      libxml2
      libxshmfence
      libX11
      libXScrnSaver
      libXcomposite
      libXcursor
      libXdamage
      libXext
      libXfixes
      libXi
      libXrandr
      libXrender
      libXtst
      libxcb
      mesa
      nspr
      nss
      openssl
      pango
      sqlite
      stdenv.cc.cc.lib
      systemd
      webkitgtk_4_1
      zlib
    ];
  };
  environment.systemPackages = with pkgs; [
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
