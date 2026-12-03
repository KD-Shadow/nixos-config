{
  description = "ytm-rs packaged for NixOS";

  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

  outputs =
    { nixpkgs, ... }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};

      version = "0.4.0";

      tarball = pkgs.fetchurl {
        url = "https://github.com/grapedjuice/ytm-rs/releases/download/v${version}/ytm-rs-portable-${version}-linux-x86_64.tar.gz";
        hash = "sha256-YLm9qYmXO2u2FRBdCMLHO5Sq/dmaH2ZCLtrk9Q1hWuI=";
      };

      # Unpack without portable.txt so the app uses its normal data dir
      # (~/.local/share/ytm-rs) instead of trying to write beside a
      # read-only Nix store binary.
      src = pkgs.runCommandLocal "ytm-rs-${version}-src" { } ''
        mkdir -p $out
        tar -xzf ${tarball} -C $out --strip-components=1
        rm -rf $out/data $out/portable.txt
      '';

      desktop = pkgs.fetchurl {
        url = "https://raw.githubusercontent.com/grapedjuice/ytm-rs/v${version}/linux/ytm-rs.desktop";
        hash = "sha256-Es8SVF0AeH3NyQktWQQYffld3Ztfs3FJLaDWLW98NWE=";
      };

      icon = pkgs.fetchurl {
        url = "https://raw.githubusercontent.com/grapedjuice/ytm-rs/v${version}/assets/icon/icon.png";
        hash = "sha256-IRg7VRlROrU8/WPCQHPY8BbcCd6/xiFTEZ06EdXOJys=";
      };

      # WebKitGTK's media backend is GStreamer. Without these plugins, the
      # sign-in webview aborts in createAudioSink() and the window stays blank.
      gst = with pkgs.gst_all_1; [
        gstreamer
        gst-plugins-base
        gst-plugins-good
        gst-plugins-bad
        gst-plugins-ugly
        gst-libav
      ];

      gstPluginPath = pkgs.lib.concatMapStringsSep ":" (p: "${p}/lib/gstreamer-1.0") gst;

      ytm-rs = pkgs.buildFHSEnv {
        name = "ytm-rs";

        targetPkgs =
          p:
          with p;
          [
            webkitgtk_4_1
            gtk3
            gdk-pixbuf
            cairo
            libsoup_3
            glib
            glib-networking
            cacert
            dbus
            openssl
            alsa-lib
            libsecret
            xdotool
            libayatana-appindicator
            libGL
            vulkan-loader
            wayland
            wayland-protocols
            libxkbcommon
            libx11
            libxcursor
            libxrandr
            libxi
            xdg-utils
          ]
          ++ gst;

        # runScript must be an executable, not inline shell: buildFHSEnv
        # generates `exec <runScript> "$@"` for /init.
        runScript = pkgs.writeShellScript "ytm-rs-inside" ''
          export GIO_EXTRA_MODULES="${pkgs.glib-networking}/lib/gio/modules''${GIO_EXTRA_MODULES:+:$GIO_EXTRA_MODULES}"
          export GIO_USE_TLS=gnutls
          export SSL_CERT_FILE=/etc/ssl/certs/ca-bundle.crt
          export SSL_CERT_DIR=/etc/ssl/certs
          export GST_PLUGIN_SYSTEM_PATH_1_0="${gstPluginPath}''${GST_PLUGIN_SYSTEM_PATH_1_0:+:$GST_PLUGIN_SYSTEM_PATH_1_0}"
          exec "${src}/ytm-rs" "$@"
        '';

        extraInstallCommands = ''
          install -Dm644 ${desktop} $out/share/applications/ytm-rs.desktop
          substituteInPlace $out/share/applications/ytm-rs.desktop \
            --replace-fail 'Name=YT Music' 'Name=ytm-rs' \
            --replace-fail 'Exec=ytm-rs' "Exec=$out/bin/ytm-rs"
          install -Dm644 ${icon} $out/share/icons/hicolor/256x256/apps/ytm-rs.png
        '';

        meta = {
          description = "Native YouTube Music client";
          homepage = "https://github.com/grapedjuice/ytm-rs";
          license = pkgs.lib.licenses.gpl3Plus;
          platforms = [ "x86_64-linux" ];
          mainProgram = "ytm-rs";
        };
      };
    in
    {
      packages.x86_64-linux = {
        default = ytm-rs;
        inherit ytm-rs;
      };
    };
}
