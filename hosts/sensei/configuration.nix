{ config, pkgs, inputs, vars, ... }:
{
  imports = [
    ./hardware-configuration.nix
    ./networking.nix
    ../../secrets/external.nix
    ./kea.nix
    ./nftables.nix
    ./unbound.nix
    ./wireguard.nix
    ./protonvpn.nix
    ./suricata.nix

    ../../modules/common.nix
    ../../modules/sudo.nix
    ../../modules/ssh.nix
    ../../modules/utilities.nix
    ../../modules/wireshark.nix  # for dumpcap, remote capture via wireshark
    ../../modules/vector.nix
    ../../modules/falco.nix
    ../../modules/cowabunga/syslog-receiver.nix
    #../../modules/cowabunga/fail2ban.nix
    ../../modules/cowabunga/shit_list.nix
  ];

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  environment.systemPackages = with pkgs; [
    ethtool
    tcpdump
    iftop
    bandwhich
    iperf3
    wireguard-tools
    conntrack-tools
    nftables
  ];

  modules.vector.enable = true; # journald + zsh history (merges with suricata's vector instance)

  modules.falco = {
    enable = true;
    enablePodman = false;
  };

  # NTP server and client
  services.chrony = {
    enable = true;
    extraConfig = ''
      bindaddress ${vars.net.sensei.ipv4DNS}
      bindaddress ${vars.net.sensei.ipv6DNS}

      allow 192.168.0.0/16
      allow ${vars.net.sensei.ipv6_prefix}
      allow fe80::/10

      pool pool.ntp.org iburst
    '';
  };

  swapDevices = [];

  system.stateVersion = "25.11";
}
