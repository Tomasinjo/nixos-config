{ config, lib, pkgs, ... }:

{
  # Dark GTK theming matching the rest of the desktop (kitty, cursors and
  # noctalia are catppuccin mocha). This themes all GTK apps, including the
  # xdg-desktop-portal-gtk file chooser dialog.
  gtk = {
    enable = true;
    theme = {
      name = "catppuccin-mocha-blue-standard";
      package = pkgs.catppuccin-gtk.override { variant = "mocha"; };
    };
    iconTheme = {
      name = "Adwaita";
      package = pkgs.adwaita-icon-theme;
    };
  };

  # xdg-desktop-portal-gtk is DBus-activated outside the session env, and
  # gsettings/dconf takes precedence over gtk's settings.ini files — so the
  # theme must also be set in dconf for the portal dialogs to pick it up.
  dconf.settings."org/gnome/desktop/interface" = {
    color-scheme = "prefer-dark";
    cursor-theme = "catppuccin-mocha-dark-cursors";
    cursor-size = 24;
    font-name = "DejaVu Sans 11";
    gtk-theme = "catppuccin-mocha-blue-standard";
    icon-theme = "Adwaita";
  };
}
