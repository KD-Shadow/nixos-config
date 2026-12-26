{ pkgs, inputs, ... }:
{
  imports = [
    ../base.nix
    inputs.yami.nixosModules.default
  ];

  # Yami shell (niri) + yami-greet login screen (replaces noctalia/umbriel stack)
  programs.yami = {
    enable = true;
    loginScreen = {
      enable = true;
      user = "sh4dow";
    };
    # keep the same extras yami ships by default (apps/tools/appTheme)
    apps = true;
    tools = true;
    appTheme = true;
  };

  # Gearlever patch (kept in sync with common.nix)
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

# plymouth setup
    boot = {
    plymouth = {
      enable = true;
      theme = "hud_3";
      themePackages = with pkgs; [
        (adi1090x-plymouth-themes.override {
          selected_themes = [ "unrap" "circle_hud" "deus_ex" "hud_3"];
        })
      ];
    };

    consoleLogLevel = 3;
    kernelParams = [
      "quiet"
      "rd.udev.log_level=3"
      "rd.systemd.show_status=auto"
    ];

    loader.timeout = 5;
  };
# zram swap
  zramSwap = {
    enable = true;
    algorithm = "zstd";
    memoryPercent = 50;
  };
  boot.kernelPackages = pkgs.linuxPackages_cachyos;

  boot.loader = {
    systemd-boot.enable = false;
    efi.canTouchEfiVariables = false;

    limine = {
      enable = true;
      efiSupport = true;
      efiInstallAsRemovable = true;
      maxGenerations = 10;

      style = {
        wallpapers = [
            ../../assets/wallpapers/wallhaven-ex.png
        ];
      };
    };
  };

  users.users.sh4dow.extraGroups = [ "docker" ];

  # yami's NixOS module configures xdg portals (FileChooser=yami, ScreenCast/GlobalShortcuts=yami-agents, rest gnome/gtk).
  # Keep common desktop services.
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
