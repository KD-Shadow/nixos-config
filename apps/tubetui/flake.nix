{
  description = "tubetui packaged for NixOS";

  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

  outputs =
    { nixpkgs, ... }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};

      version = "0.8.8";

      tubetui = pkgs.stdenv.mkDerivation {
        pname = "tubetui";
        inherit version;

        src = pkgs.fetchurl {
          url = "https://github.com/polblancoo/tubetui/releases/download/v${version}/tubetui-x86_64-linux.tar.gz";
          hash = "sha256-gPdLPbizues8HyPgk7hsxE3lTN7TzSbA2FzML/n6Mc4=";
        };

        sourceRoot = "tubetui";

        nativeBuildInputs = [ pkgs.autoPatchelfHook ];
        buildInputs = [
          pkgs.glibc
          pkgs.stdenv.cc.cc.lib
        ];

        installPhase = ''
          runHook preInstall
          install -Dm755 tubetui $out/bin/tubetui
          runHook postInstall
        '';

        meta = {
          description = "YouTube and local media in the terminal, played through mpv";
          homepage = "https://github.com/polblancoo/tubetui";
          license = pkgs.lib.licenses.agpl3Only;
          platforms = [ "x86_64-linux" ];
          mainProgram = "tubetui";
        };
      };

      icon48 = pkgs.fetchurl {
        url = "https://raw.githubusercontent.com/polblancoo/tubetui/v${version}/packaging/linux/tubetui-48.png";
        hash = "sha256-pIwNTMnQdpJqaPnrrv3KpGh1oIAhdl6+bJ6WDOxKqNk=";
      };

      icon128 = pkgs.fetchurl {
        url = "https://raw.githubusercontent.com/polblancoo/tubetui/v${version}/packaging/linux/tubetui-128.png";
        hash = "sha256-FxA9r1QbYYLFka4PlZyHTjQIDcUjEawqY/zTnwrRUhE=";
      };

      icon256 = pkgs.fetchurl {
        url = "https://raw.githubusercontent.com/polblancoo/tubetui/v${version}/packaging/linux/tubetui-256.png";
        hash = "sha256-8fkmTnKgPLfHYgdSENRa1VOYQpmlTAPVZuoGo6dEOew=";
      };

      iconSvg = pkgs.fetchurl {
        url = "https://raw.githubusercontent.com/polblancoo/tubetui/v${version}/packaging/linux/tubetui.svg";
        hash = "sha256-tXL1Medr8Ol3fmZthRBczzXA/djNDmV+5DkyjsqldTc=";
      };

      icons = pkgs.runCommand "tubetui-${version}-icons" { } ''
        install -Dm644 ${icon48} $out/share/icons/hicolor/48x48/apps/tubetui.png
        install -Dm644 ${icon128} $out/share/icons/hicolor/128x128/apps/tubetui.png
        install -Dm644 ${icon256} $out/share/icons/hicolor/256x256/apps/tubetui.png
        install -Dm644 ${iconSvg} $out/share/icons/hicolor/scalable/apps/tubetui.svg
      '';

      # A launcher started from inside herdr/tmux/zellij inherits those marker
      # vars, and tubetui then disables thumbnails and embedded video even
      # though kitty supports both. Strip them before starting kitty.
      launcher = pkgs.writeShellScriptBin "tubetui-kitty" ''
        unset HERDR_ENV TMUX ZELLIJ
        exec ${pkgs.lib.getExe pkgs.kitty} --class tubetui --title tubetui ${pkgs.lib.getExe tubetui} "$@"
      '';

      desktop = pkgs.makeDesktopItem {
        name = "tubetui";
        desktopName = "tubetui";
        genericName = "YouTube in the terminal";
        comment = "Browse and watch YouTube from the terminal";
        exec = "${launcher}/bin/tubetui-kitty";
        icon = "tubetui";
        terminal = false;
        categories = [
          "AudioVideo"
          "Video"
          "Player"
          "ConsoleOnly"
        ];
        keywords = [
          "youtube"
          "video"
          "mpv"
          "terminal"
        ];
        startupWMClass = "tubetui";
      };

      app = pkgs.symlinkJoin {
        name = "tubetui-${version}";
        paths = [
          tubetui
          launcher
          desktop
          icons
        ];
        meta = tubetui.meta // {
          mainProgram = "tubetui";
        };
      };
    in
    {
      packages.x86_64-linux = {
        default = app;
        tubetui = app;
      };
    };
}
