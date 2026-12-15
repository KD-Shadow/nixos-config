{ inputs, pkgs, ... }:

let
  # ZapFast uses rfd's XDG portal backend, which dlopens libdbus-1.so at
  # runtime. It is not in the default loader path, so rfd silently falls back
  # to zenity (not installed) and no file chooser opens. Add it to the
  # wrapper's LD_LIBRARY_PATH so Luciole handles Save/Open dialogs.
  zapfast = pkgs.symlinkJoin {
    name = "zapfast-${pkgs.zapfast.version}";
    paths = [ pkgs.zapfast ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      wrapProgram $out/bin/zapfast \
        --prefix LD_LIBRARY_PATH : ${pkgs.lib.makeLibraryPath [ pkgs.dbus.lib ]}
    '';
  };
in
{
  imports = [ inputs.zapfast.homeManagerModules.default ];

  programs.zapfast = {
    enable = true;
    package = zapfast;

    settings = {
      app_lock_after = "fifteen_minutes";
      auto_download = true;
      check_for_updates = true;
      custom_theme = "noctalia.json";
      custom_titlebar = false;
      dark_wallpaper_color = "black";
      download_updates_automatically = false;
      enter_sends = true;
      font = "system";
      group_sounds = true;
      keep_chats_archived = true;
      keep_running_in_background = false;
      mention_sound = "alert";
      message_sound = "receive";
      notification_content = true;
      notifications = true;
      pause_other_media = true;
      save_contacts_to_phone = true;
      send_read_receipts = true;
      send_typing = true;
      show_shortcut_hints = true;
      show_wallpaper = true;
      theme = "system";
      voice_speed = 1.0;
      wallpaper_color = "theme";
      zoom = 0.8;
    };
  };
}
