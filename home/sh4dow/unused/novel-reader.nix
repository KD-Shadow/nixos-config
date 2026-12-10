{ config, lib, pkgs, ... }:

let
  readerSrc = ../../../assets/qs-novel;
  readerDir = "${config.home.homeDirectory}/.local/share/qs-novel";
  readerRepo = "${config.home.homeDirectory}/nixos-config/assets/qs-novel";

  # The backend needs requests, curl_cffi (Cloudflare) and Pillow (WebP covers).
  pythonEnv = pkgs.python3.withPackages (ps: [
    ps.requests
    ps.curl-cffi
    ps.pillow
  ]);

  launcher = pkgs.writeShellScript "qs-novel" ''
    set -euo pipefail

    export QS_NOVEL_PYTHON=${pythonEnv}/bin/python3

    # --no-duplicate makes a second launch exit instead of starting another
    # backend on 127.0.0.1:5151.
    exec ${lib.getExe pkgs.quickshell} --no-duplicate --path ${readerDir}
  '';
in
{
  # Editable install: the app directory points at the repo, so QML changes and
  # the Noctalia-generated colors/Colors.json apply without rebuilding.
  home.file.".local/share/qs-novel".source =
    config.lib.file.mkOutOfStoreSymlink readerRepo;

  home.file.".local/share/icons/hicolor/scalable/apps/qs-novel.svg".source =
    "${readerSrc}/icon.svg";

  home.file.".local/bin/qs-novel".source = launcher;

  xdg.desktopEntries.novel-reader = {
    name = "Novel Reader";
    genericName = "Novel Reader";
    comment = "Browse, search and read novels";
    exec = "${config.home.homeDirectory}/.local/bin/qs-novel";
    icon = "qs-novel";
    terminal = false;
    categories = [ "Network" "Utility" ];
    startupNotify = true;
  };
}
