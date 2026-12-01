{
  description = "Strata file manager on NixOS";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
  };

  outputs = { self, nixpkgs, ... }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];

      forAllSystems = f:
        builtins.listToAttrs (
          map
            (system: {
              name = system;
              value = f system;
            })
            systems
        );
    in
    {
      packages = forAllSystems (system:
        let
          pkgs = import nixpkgs { inherit system; };
          lib = pkgs.lib;

          strataVersion = "1.2.2";
          strataTarget =
            if system == "x86_64-linux" then
              "x86_64-unknown-linux-gnu"
            else
              "aarch64-unknown-linux-gnu";

          strataTarball = pkgs.fetchurl {
            url = "https://github.com/lgse/strata/releases/download/v${strataVersion}/strata-${strataVersion}-${strataTarget}.tar.gz";
            hash =
              if system == "x86_64-linux" then
                "sha256-OpVZKS/FzR4AOMV+7mUmke37o1Cb2sXqVUJNkbv5rfQ="
              else
                "sha256-jcC/P05i4cfYlLu33aFQBgGSU4RDQvnF3qM2OLMIVg0=";
          };

          strataSrc = pkgs.stdenv.mkDerivation {
            pname = "strata-src";
            version = strataVersion;

            src = strataTarball;

            unpackPhase = ''
              tar -xzf $src
            '';

            installPhase = ''
              mkdir -p $out
              cp -r strata-${strataVersion}-${strataTarget}/* $out/
            '';
          };

          integrationFiles =
            name: strata: files:
            pkgs.runCommand "strata-${name}" { strataBin = lib.getExe strata; } (
              lib.concatMapStrings
                ({ source, target }: ''
                  install -Dm644 ${source} "$out/${target}"
                  ${pkgs.gnused}/bin/sed -i \
                    -e "s|@STRATA_EXECUTABLE@|$strataBin|g" \
                    -e "s|/usr/bin/strata|$strataBin|g" \
                    "$out/${target}"
                '')
                files
            );

          fhs = pkgs.buildFHSEnv {
            name = "strata-fhs";
            targetPkgs = pkgs: with pkgs; [
              bubblewrap gtk4 pango gdk-pixbuf cairo graphene glib poppler
              gtksourceview5 fontconfig stdenv.cc.cc.lib
              gst_all_1.gstreamer gst_all_1.gst-plugins-base gst_all_1.gst-plugins-good
              glib-networking gvfs xdg-utils
              libpng libjpeg_turbo librsvg libwebp
              util-linux
              shared-mime-info
              hicolor-icon-theme
              gdk-pixbuf
              librsvg
              libavif
              libjxl
              webp-pixbuf-loader
              libheif
              ffmpeg
              ffmpegthumbnailer
              squashfsTools
            ];
            runScript = "bash";
            extraBuildCommands = ''
              mkdir -p $out/usr/lib64/gdk-pixbuf-2.0/2.10.0
              GDK_PIXBUF_MODULEDIR=${pkgs.gdk-pixbuf}/lib/gdk-pixbuf-2.0/2.10.0/loaders ${pkgs.gdk-pixbuf.dev}/bin/gdk-pixbuf-query-loaders 2>/dev/null | ${pkgs.gnused}/bin/sed "s|${pkgs.gdk-pixbuf}/lib|/usr/lib64|g" > $out/usr/lib64/gdk-pixbuf-2.0/2.10.0/loaders.cache.tmp
              mv $out/usr/lib64/gdk-pixbuf-2.0/2.10.0/loaders.cache.tmp $out/usr/lib64/gdk-pixbuf-2.0/2.10.0/loaders.cache
            '';
          };

          strata = pkgs.stdenv.mkDerivation (finalAttrs: {
            pname = "strata";
            version = strataVersion;
            dontUnpack = true;

            installPhase = ''
              mkdir -p $out/bin $out/share/applications $out/share/icons/hicolor/scalable/apps
              cat > $out/bin/strata << SCRIPT
#!/usr/bin/env bash
export XDG_DATA_DIRS=${strataSrc}/share:\''${XDG_DATA_DIRS:-/run/current-system/sw/share}
exec ${fhs}/bin/strata-fhs -c "cd /home/sh4dow && STRATA_SANDBOX_ROOT=/nix/store ${strataSrc}/strata \"\$@\"" _ "\$@"
SCRIPT
              chmod +x $out/bin/strata
              install -Dm644 ${strataSrc}/io.github.lgse.Strata.desktop $out/share/applications/io.github.lgse.Strata.desktop
              ${pkgs.gnused}/bin/sed -i "s|Exec=strata |Exec=$out/bin/strata |g" $out/share/applications/io.github.lgse.Strata.desktop
              install -Dm644 ${strataSrc}/io.github.lgse.Strata.svg $out/share/icons/hicolor/scalable/apps/io.github.lgse.Strata.svg
            '';

            meta.mainProgram = "strata";

            passthru = {
              fileChooserPortal = integrationFiles "file-chooser-portal" finalAttrs.finalPackage [
                {
                  source = "${strataSrc}/portal/strata.portal";
                  target = "share/xdg-desktop-portal/portals/strata.portal";
                }
                {
                  source = "${strataSrc}/portal/org.freedesktop.impl.portal.desktop.strata.service.in";
                  target = "share/dbus-1/services/org.freedesktop.impl.portal.desktop.strata.service";
                }
              ];

              fileManagerService = integrationFiles "file-manager-service" finalAttrs.finalPackage [
                {
                  source = "${strataSrc}/io.github.lgse.Strata.FileManager1.service";
                  target = "share/dbus-1/services/org.freedesktop.FileManager1.service";
                }
              ];
            };
          });
        in
        rec {
          inherit strata;
          default = strata;
        }
      );
    };
}
