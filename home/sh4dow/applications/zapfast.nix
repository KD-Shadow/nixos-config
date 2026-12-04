{ inputs, pkgs, ... }:

{
  imports = [ inputs.zapfast.homeManagerModules.default ];

  programs.zapfast = {
    enable = true;
    package = pkgs.zapfast;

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
