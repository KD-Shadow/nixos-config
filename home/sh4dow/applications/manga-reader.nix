{ config, lib, pkgs, ... }:

let
  readerSrc = ../../../assets/qs-manga;
  readerDir = "${config.home.homeDirectory}/.local/share/qs-manga";
  readerRepo = "${config.home.homeDirectory}/nixos-config/assets/qs-manga";

  # The backend needs requests and curl_cffi (Cloudflare). ffmpeg is used by
  # the image proxy to convert WebP covers for Qt environments without WebP.
  pythonEnv = pkgs.python3.withPackages (ps: [
    ps.requests
    ps.curl-cffi
  ]);

  launcher = pkgs.writeShellScript "qs-manga" ''
    set -euo pipefail

    export QS_MANGA_PYTHON=${pythonEnv}/bin/python3
    export PATH=${lib.makeBinPath [ pkgs.ffmpeg ]}:$PATH

    # --no-duplicate makes a second launch exit instead of starting another
    # backend on 127.0.0.1:5150.
    exec ${lib.getExe pkgs.quickshell} --no-duplicate --path ${readerDir}
  '';
in
{
  # Editable install: the app directory points at the repo, so QML/Python
  # changes and the Noctalia-generated colors/Colors.json apply without rebuilding.
  home.file.".local/share/qs-manga".source =
    config.lib.file.mkOutOfStoreSymlink readerRepo;

  home.file.".local/share/icons/hicolor/scalable/apps/qs-manga.svg".source =
    "${readerSrc}/icon.svg";

  home.file.".local/bin/qs-manga".source = launcher;

  xdg.desktopEntries.manga-reader = {
    name = "Manga Reader";
    genericName = "Manga Reader";
    comment = "Browse, search and read manga";
    exec = "${config.home.homeDirectory}/.local/bin/qs-manga";
    icon = "qs-manga";
    terminal = false;
    categories = [ "Network" "Graphics" "Utility" ];
    startupNotify = true;
  };
}
