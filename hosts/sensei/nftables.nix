{
  config,
  lib,
  pkgs,
  vars,
  inputs,
  ...
}:

let
  aliases = {
    internal_ipv4 = "10.0.0.0/8, 172.16.0.0/12, 192.168.0.0/16";
  };

  # Collect members from every VLAN in net.nix that has a members attribute.
  vlanMembers = lib.concatLists (
    lib.mapAttrsToList (_: vlan: lib.attrValues (vlan.members or {}))
      (lib.filterAttrs (_: vlan: builtins.isAttrs vlan && vlan ? members) vars.net.sensei)
  );

  memberIps = members: lib.concatStringsSep ", " (map (m: m.ip) members);
  allowOutIps = memberIps (
    builtins.filter (m: (m.allow_out or false) == true) vlanMembers
  );
  denyOutIps = memberIps (
    builtins.filter (m: (m.allow_out or null) == false) vlanMembers
  );

  allowOutRules = lib.optionalString (allowOutIps != "") ''
    # members explicitly allowed to access the internet (allow_out = true)
    ip saddr { ${allowOutIps} } ip daddr != { ${aliases.internal_ipv4} } accept
  '';
  denyOutRules = lib.optionalString (denyOutIps != "") ''
    # members explicitly denied internet access (allow_out = false)
    ip saddr { ${denyOutIps} } ip daddr != { ${aliases.internal_ipv4} } drop
  '';

  getContainers = import ../../helpers/get-containers.nix { inherit inputs lib; };
  serviceWithInternetAccess = getContainers {
      filter = name: c: (c.labels."requires.internet" or "false") == "true";
  };

  containers_allow_out_ip4 = lib.concatMapAttrsStringSep ", " (
    name: value: value.labels."address.ipv4"
  ) serviceWithInternetAccess;

  containers_allow_out_ip6 = lib.concatMapAttrsStringSep ", " (
    name: value: value.labels."address.ipv6"
  ) serviceWithInternetAccess;

  containers = inputs.self.nixosConfigurations.zenki.config.virtualisation.oci-containers.containers;
  cip4 = container_name: containers.${container_name}.labels."address.ipv4";
  cip6 = container_name: containers.${container_name}.labels."address.ipv6";

in
{
  networking.nat.enable = false;
  networking.firewall.enable = false;

  networking.nftables = {
    enable = true;
    ruleset = ''
            table inet filter {
              chain input {
                type filter hook input priority 0; policy drop;
                ct state { established, related } accept

                ct state invalid drop

                ip protocol icmp accept
                ip6 nexthdr icmpv6 accept

                iifname "lo" accept
                
                iifname "wg0" accept

                # DHCPv6 client
                iifname "ppp0" udp dport 546 accept 

                # Wireguard port on WAN
                iifname "ppp0" udp dport 8080 accept
      	        iifname "lo-wg" udp dport 8080 accept

                # Block everything else from WAN
                iifname "ppp0" drop

                # DHCPv4
                iifname {
                  ${vars.net.sensei.common-vlan.name},
                  ${vars.net.sensei.guest-vlan.name}, 
                  ${vars.net.sensei.iot-vlan.name},
                  ${vars.net.sensei.lab-vlan.name}
                } udp dport 67 accept

                ############ Guest ############
                iifname ${vars.net.sensei.guest-vlan.name} drop
                ip  daddr ${vars.net.sensei.ipv4DNS} udp dport { 53, 123 } accept
                ip6 daddr ${vars.net.sensei.ipv6DNS} udp dport { 53, 123 } accept

                ############ IoT ############
                # IoT clients may query sensei's unbound for internal names; external
                # names are tagged iot and REFUSED there. NTP is provided by sensei too.
                iifname ${vars.net.sensei.iot-vlan.name} ip daddr ${vars.net.sensei.ipv4DNS} udp dport { 53, 123 } accept
                iifname ${vars.net.sensei.iot-vlan.name} ip daddr ${vars.net.sensei.ipv4DNS} tcp dport 53 accept
                iifname ${vars.net.sensei.iot-vlan.name} drop

                ############ mgmt on LACP interface ############
                ether saddr ${vars.net.sensei.common-vlan.members.t14g6_wifi.mac} ip  daddr ${vars.net.sensei.mgmt-vlan.ipv4.gateway} tcp dport 22 accept
                ether saddr ${vars.net.sensei.common-vlan.members.t14g6.mac}      ip  daddr ${vars.net.sensei.mgmt-vlan.ipv4.gateway} tcp dport 22 accept
                ether saddr ${vars.net.sensei.common-vlan.members.t14g6_wifi.mac} ip6 daddr ${vars.net.sensei.mgmt-vlan.ipv6.gateway} tcp dport 22 accept
                ether saddr ${vars.net.sensei.common-vlan.members.t14g6.mac}      ip6 daddr ${vars.net.sensei.mgmt-vlan.ipv6.gateway} tcp dport 22 accept
                
                iifname "wg0" ip  daddr ${vars.net.sensei.mgmt-vlan.ipv4.gateway} tcp dport 22 accept
                iifname "wg0" ip6 daddr ${vars.net.sensei.mgmt-vlan.ipv6.gateway} tcp dport 22 accept


                ############ Podman containers -> DNS ############
                iifname "${vars.net.sensei.server-vlan.name}" ip  saddr ${vars.net.zenki.containers.subnet} ip  daddr ${vars.net.sensei.ipv4DNS} udp dport 53 accept
                iifname "${vars.net.sensei.server-vlan.name}" ip  saddr ${vars.net.zenki.containers.subnet} ip  daddr ${vars.net.sensei.ipv4DNS} tcp dport 53 accept
                iifname "${vars.net.sensei.server-vlan.name}" ip6 saddr ${vars.net.zenki.containers.subnet6} ip6 daddr ${vars.net.sensei.ipv6DNS} udp dport 53 accept
                iifname "${vars.net.sensei.server-vlan.name}" ip6 saddr ${vars.net.zenki.containers.subnet6} ip6 daddr ${vars.net.sensei.ipv6DNS} tcp dport 53 accept

                ############ From server ############
                ip saddr ${vars.net.zenki.server-vlan.ipv4Address} ip daddr ${vars.net.sensei.mgmt-vlan.ipv4.gateway} udp dport 514 accept

              }

              chain forward {
                type filter hook forward priority 0; policy drop;

                ct state { established, related } accept

                ${denyOutRules}
                ${allowOutRules}
                
                ############ MGMT ############
                iifname "bond0" accept

                ############ Users ############
                ether saddr ${vars.net.sensei.common-vlan.members.t14g6_wifi.mac} accept
                ether saddr ${vars.net.sensei.common-vlan.members.t14g6.mac}      accept

                # To traefik
                iifname "${vars.net.sensei.common-vlan.name}" ip  daddr ${cip4 "traefik-app"} accept
                iifname "${vars.net.sensei.common-vlan.name}" ip6 daddr ${cip6 "traefik-app"} accept

                # Speakers to MA
                iifname "${vars.net.sensei.common-vlan.name}" ip saddr { ${vars.net.sensei.common-vlan.members.pergola_polk.ip}, ${vars.net.sensei.common-vlan.members.dnevna_polk.ip} } ip daddr ${cip4 "music-assistant-app"} tcp dport 8097 accept 

                iifname "${vars.net.sensei.common-vlan.name}" ip  daddr ${vars.net.zenki.containers.subnet}  drop
                iifname "${vars.net.sensei.common-vlan.name}" ip6 daddr ${vars.net.zenki.containers.subnet6} drop

                iifname "${vars.net.sensei.common-vlan.name}" accept


                ############ Guest ############
                iifname "${vars.net.sensei.guest-vlan.name}" ip daddr != { ${aliases.internal_ipv4} } accept


                ############ IoT ############

                # shelly 3EM to HA
                iifname "${vars.net.sensei.iot-vlan.name}" ip saddr ${vars.net.sensei.iot-vlan.members.shelly_3EM.ip} ip daddr ${cip4 "home-assistant-app"} tcp dport 5683 accept

                # mqtt clients to mosquitto
                iifname "${vars.net.sensei.iot-vlan.name}" ip daddr ${cip4 "home-assistant-mqtt"} tcp dport 1883 accept


                ############ Server ############

                # allow any destination
                iifname "${vars.net.sensei.server-vlan.name}" ip  saddr ${vars.net.zenki.server-vlan.ipv4Address} accept
                iifname "${vars.net.sensei.server-vlan.name}" ip6 saddr ${vars.net.zenki.server-vlan.ipv6Address} accept

                # To traefik from internet
                iifname { "ppp0", "${vars.net.sensei.common-vlan.name}" } ip  daddr ${cip4 "traefik-app"} tcp dport { 80, 443 } accept
                iifname { "ppp0", "${vars.net.sensei.common-vlan.name}" } ip6 daddr ${cip6 "traefik-app"} tcp dport { 80, 443 } accept


                ############ Lab (VLAN 69) - routed via VPS ############
                #iifname "${vars.net.sensei.lab-vlan.name}" accept
                iifname "${vars.net.sensei.lab-vlan.name}" ip daddr ${vars.net.vps.ipv4Address} accept
                # use below for SCP file transfer via sensei 
      	        #iifname "${vars.net.sensei.lab-vlan.name}" ip daddr ${vars.net.sensei.mgmt-vlan.ipv4.subnet}/${vars.net.sensei.mgmt-vlan.ipv4.mask} accept


                ############ wireguard ############
                iifname "wg0" accept

                ############ Podman containers ############

                # port forwarded, torrents
                iifname "ppp0" ip  daddr ${cip4 "qbittorrent-app"} tcp dport 51413 accept
                iifname "ppp0" ip  daddr ${cip4 "qbittorrent-app"} udp dport 51413 accept
                iifname "ppp0" ip6 daddr ${cip6 "qbittorrent-app"} tcp dport 51413 accept
                iifname "ppp0" ip6 daddr ${cip6 "qbittorrent-app"} udp dport 51413 accept

                # music assistant to speakers
                iifname "${vars.net.sensei.server-vlan.name}" ip saddr ${cip4 "music-assistant-app"} ip daddr { ${vars.net.sensei.common-vlan.members.pergola_polk.ip}, ${vars.net.sensei.common-vlan.members.dnevna_polk.ip} } accept

                # home assistant everywhere
                iifname ${vars.net.sensei.server-vlan.name} ip  saddr ${cip4 "home-assistant-app"} accept
                iifname ${vars.net.sensei.server-vlan.name} ip6 saddr ${cip6 "home-assistant-app"} accept

                # esphome to IoT
                iifname ${vars.net.sensei.server-vlan.name} ip saddr ${cip4 "esphome-app"} oifname "${vars.net.sensei.iot-vlan.name}" accept

                # frigate to cameras
                iifname ${vars.net.sensei.server-vlan.name} ip saddr ${cip4 "frigate-app"} ip daddr { ${vars.net.sensei.iot-vlan.members.reo-terasa_2.ip}, ${vars.net.sensei.iot-vlan.members.reo-terasa_1.ip}, ${vars.net.sensei.iot-vlan.members.reo-dvorisce.ip}, ${vars.net.sensei.iot-vlan.members.reo-dnevna.ip}, ${vars.net.sensei.iot-vlan.members.reo-jedilnica.ip}, ${vars.net.sensei.iot-vlan.members.reo-sredina.ip}, ${vars.net.sensei.iot-vlan.members.doorbell.ip} } accept
                
                # allow outbound, based on podman labels
                ip  saddr { ${containers_allow_out_ip4} } oifname "ppp0" accept
                ip6 saddr { ${containers_allow_out_ip6} } oifname "ppp0" accept
              }

              chain output {
                type filter hook output priority 0; policy accept;
              }
            }

            table ip nat {
              chain prerouting {
                type nat hook prerouting priority dstnat; policy accept;

                ip daddr 192.168.50.80 dnat to 193.77.156.2

                # Port forwarding
                iifname { "ppp0", "${vars.net.sensei.common-vlan.name}", wg0 } ip daddr ${vars.net.sensei.ipv4_public} tcp dport 443 dnat to ${cip4 "traefik-app"}:443
                iifname { "ppp0", "${vars.net.sensei.common-vlan.name}", wg0 } ip daddr ${vars.net.sensei.ipv4_public} tcp dport  80 dnat to ${cip4 "traefik-app"}:80
                iifname "ppp0" tcp dport 51413 dnat to ${cip4 "qbittorrent-app"}:51413
                iifname "ppp0" udp dport 51413 dnat to ${cip4 "qbittorrent-app"}:51413
              }

              chain postrouting {
                type nat hook postrouting priority srcnat; policy accept;
                
                # Hairpin NAT for Traefik
                ip saddr ${vars.net.sensei.common-vlan.ipv4.subnet}/${vars.net.sensei.common-vlan.ipv4.mask} ip daddr ${cip4 "traefik-app"} tcp dport { 80, 443 } snat to ${vars.net.sensei.common-vlan.ipv4.gateway}
                ip saddr ${vars.net.sensei.wireguard.ipv4.subnet}/${vars.net.sensei.wireguard.ipv4.mask}     ip daddr ${cip4 "traefik-app"} tcp dport { 80, 443 } snat to ${vars.net.sensei.wireguard.ipv4.gateway}
                
                # Outbound NAT (Masquerade on WAN)
                oifname "ppp0" masquerade

                # Outbound NAT for VPN (VLAN 69 traffic)
                ip saddr ${vars.net.sensei.lab-vlan.ipv4.subnet}/${vars.net.sensei.lab-vlan.ipv4.mask} oifname "protonvpn" masquerade
              }
            }

            table inet mss-clamp {
                chain forward {
                    type filter hook forward priority filter; policy accept;
                    tcp flags syn tcp option maxseg size set 1340 oifname "ppp*"
                    tcp flags syn tcp option maxseg size set 1340 iifname {
                      "bond0",
                      "${vars.net.sensei.common-vlan.name}",
                      "${vars.net.sensei.guest-vlan.name}",
                      "${vars.net.sensei.iot-vlan.name}",
                      "${vars.net.sensei.server-vlan.name}",
                      "${vars.net.sensei.lab-vlan.name}"
                    }
                }
            }
    '';
  };
}
