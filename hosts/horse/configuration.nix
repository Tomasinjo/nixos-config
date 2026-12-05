{ config, pkgs, inputs, vars, ... }:
{
  imports = [
    ./hardware-configuration.nix
    ./networking.nix
    ../../modules/common.nix
    ../../modules/desktop/pi.nix
    ../../modules/sudo.nix
    ../../modules/docker/init.nix
    ../../modules/utilities.nix
  ];

  wsl.enable = true;
  wsl.defaultUser = vars.username;

  environment.systemPackages = with pkgs; [
    dnsmasq
    wireguard-tools
    direnv # for python projects so vscode recognizes nix shell
    nix-direnv
    uv
  ];

  system.stateVersion = "26.11";
}
