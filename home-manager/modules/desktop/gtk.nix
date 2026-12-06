{ config, lib, pkgs, ... }:

{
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
    gtk4.theme = config.gtk.theme;
  };

  dconf.settings."org/gnome/desktop/interface" = {
    color-scheme = "prefer-dark";
    cursor-theme = "catppuccin-mocha-dark-cursors";
    cursor-size = 24;
    font-name = "DejaVu Sans 11";
    gtk-theme = "catppuccin-mocha-blue-standard";
    icon-theme = "Adwaita";
  };
}
