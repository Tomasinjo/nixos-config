{ config, pkgs, ... }:

{
  programs.discord.enable = true;
  # discord rewrites its settings.json at runtime, so let it own the file
  home.file."${config.xdg.configHome}/discord/settings.json".enable = false;
  home.packages = with pkgs; [
    appimage-run
  ];
}
