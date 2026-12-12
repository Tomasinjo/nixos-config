{ config, pkgs, inputs, vars, ... }:
{
  imports = [
    ./hardware-configuration.nix
    ./networking.nix
    ../../modules/common.nix
    ../../modules/desktop/niri.nix
    ../../modules/desktop/pi.nix
    ../../modules/sudo.nix
    ../../modules/ssh.nix
    ../../modules/docker/init.nix
    ../../modules/utilities.nix
    ../../modules/printing.nix
    ../../modules/virtual-machines/virt-manager.nix
    ../../modules/wireshark.nix
    ../../modules/hardware/intel/intel-qsv.nix
    ../../modules/hardware/upower.nix
    ../../modules/vector.nix
  ];

  modules.vector.enable = true; # journald + zsh history

  # deploy-rs: self-deploy via loopback-only sshd
  modules.ssh.sshLocalhostOnly = true;

  # Boot configuration
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # Gnome keyring daemon for secrets management
  services.gnome.gnome-keyring.enable = true;

  hardware.bluetooth.enable = true;
  programs.kdeconnect.enable = true;

  # streaming client
  services.punktfunk.client = {
    enable = true;
    openFirewall = true;
  };

  environment.systemPackages = with pkgs; [
    ntfs3g
    dnsmasq
    wireguard-tools
    direnv # for python projects so vscode recognizes nix shell
    nix-direnv
    glib # required by phone connect plugin for nocatalia
    uv
    nodejs
  ];

  programs.wireshark.package = pkgs.wireshark;

  # for platformio
  programs.nix-ld.enable = true;
  programs.nix-ld.libraries = with pkgs; [
    stdenv.cc.cc
    zlib
    glibc
  ];

  boot.kernelModules = [ "drivetemp" ];  # for reading HDD temps
  users.users.${vars.username}.extraGroups = [ "dialout" ]; # for flashing microcontrolers

  # CPU governor configuration for better performance
  # schedutil provides good balance between performance and power efficiency
  powerManagement.cpuFreqGovernor = "schedutil";

  system.stateVersion = "25.11";
}
