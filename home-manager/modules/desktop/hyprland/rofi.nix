{ pkgs, ... }:

{
  home.packages = [ pkgs.papirus-icon-theme ];

  programs.rofi = {
    enable = true;
    package = pkgs.rofi;
    theme = "material";
    # home-manager 26.11: rofi.extraConfig was renamed to rofi.settings
    settings = {
      show-icons = true;
      icon-theme = "Papirus";
    };
  };
}