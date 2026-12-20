{ config, lib, pkgs, vars, inputs, ... }:

let
  # create zenki.internal dns entries for containers
  getContainers = import ../../helpers/get-containers.nix { inherit inputs lib; };
  containers = getContainers {};
  dnsDomain = vars.net.zenki.containers.dnsDomain;
  domain = vars.net.domain;
  internalDomain = vars.net.internalDomain;

  # DNS records for all VLAN members defined in net.nix, including members
  # without a MAC address (static-IP hosts that are not DHCP reservations).
  vlanNames = [ "common-vlan" "guest-vlan" "iot-vlan" "server-vlan" "mgmt-vlan" "lab-vlan" ];
  membersByVlan = lib.genAttrs vlanNames
    (vlan: lib.attrValues (vars.net.sensei.${vlan}.members or {}));
  members = lib.concatLists (lib.attrValues membersByVlan);
  nonIotMembers = lib.concatLists (
    lib.attrValues (removeAttrs membersByVlan [ "iot-vlan" ])
  );
  memberDnsRecords = lib.concatMap (m:
    [ ''"${m.hostname}.${internalDomain}. IN A ${m.ip}"'']
    ++ lib.optionals (m ? ipv6) [ ''"${m.hostname}.${internalDomain}. IN AAAA ${m.ipv6}"'' ]
  ) members;

  # Members explicitly allowed to reach the internet from net.nix
  allowOutIps = map (m: m.ip) (
    builtins.filter (m: (m.allow_out or false) == true) members
  );

  # Outside the IoT VLAN (which is default-closed below), tag members that
  # explicitly set allow_out = false so they cannot resolve external names.
  noOutIps = map (m: "${m.ip}/32") (
    builtins.filter (m: (m.allow_out or null) == false) nonIotMembers
  );

  # traefik container, the reverse proxy all public service hostnames point to
  traefikIpv6 =
    let traefik = containers."traefik-app" or (throw "unbound.nix: traefik-app container not found");
    in traefik.labels."address.ipv6" or (throw "unbound.nix: traefik-app has no address.ipv6 label");

  # public service hostnames, set by the oci framework from the web argument
  # (dns.pub_name label, comma-separated for services with extra public names).
  # served under the public domain local-zone below instead of the public wildcard.
  publicHosts = lib.unique (
    lib.filter (host: host != "")
      (lib.concatMap (c: lib.splitString "," (c.labels."dns.pub_name" or ""))
        (lib.attrValues containers))
  );
  publicDnsRecords = lib.concatMap (host: [
    ''"${host}.${domain}. IN A ${vars.net.sensei.ipv4_public}"''
    ''"${host}.${domain}. IN AAAA ${traefikIpv6}"''
  ]) publicHosts;

  dnsRecords = lib.concatLists (
    lib.mapAttrsToList (_: c: [
      ''"${c.labels."dns.name"}.${dnsDomain}. IN A ${c.labels."address.ipv4"}"''
      ''"${c.labels."dns.name"}.${dnsDomain}. IN AAAA ${c.labels."address.ipv6"}"''
    ]) containers
  );
in
{
  services.unbound = {
    enable = true;
    # run unbound-checkconf on the generated config at build time (the module
    # default is off because of the remote-control section it always adds —
    # which let a quoting error slip through unnoticed once)
    checkconf = true;
    settings = {
      server = {
        tls-cert-bundle = "/etc/ssl/certs/ca-certificates.crt";
        interface = [
          "${vars.net.sensei.ipv4DNS}"
          "${vars.net.sensei.ipv6DNS}"
          "127.0.0.1"
        ];
        port = 53;
        
        access-control = [
          "192.168.0.0/16 allow"
          "${vars.net.sensei.ipv6_prefix} allow"
          "${vars.net.zenki.containers.subnet} allow" # # allow containers to use dns (but that should be rare, they can resolve with aardvark)
        ];

        # DNS isolation: tagged clients only get answers from
        # local-zone/local-data, external names are refused instead of forwarded
        # upstream. The IoT VLAN is default-closed; members in other VLANs are
        # tagged if they explicitly set allow_out = false. Per-IP exceptions for
        # internet-allowed members below.
        define-tag = ''"iot"'';
        access-control-tag = [
          ''${vars.net.sensei.iot-vlan.ipv4.subnet}/${vars.net.sensei.iot-vlan.ipv4.mask} iot''
        ] ++ map (ip: ''${ip} iot'') noOutIps;
      
	      module-config = "'respip validator iterator'"; # respip-enables rpz blocklist. validator=enables dnssec. iterator=queries upstream, necessary.

        local-data = memberDnsRecords ++ dnsRecords ++ publicDnsRecords;

        local-zone = [
          ''"${internalDomain}." static''
          ''"${dnsDomain}." static'' # return nxdomain for internal domains so they dont leak outside
          ''"${domain}." static''
          ''"." refuse'' # refuse everything else for iot-tagged clients (local-zone-tag below)
        ];
        # the "." refuse zone above applies only to clients tagged iot
        local-zone-tag = [ ''"." iot'' ];
        # members with allow_out (same exceptions as the nftables forward
        # chain) keep normal recursion
        local-zone-override = map (ip: ''"." ${ip} transparent'') allowOutIps;

        # Prevents upstream from returning private addresses, protects from DNS rebinding
        # Applies only to upstream responses, local-data overrides will not be affected.
        private-address = [
          "10.0.0.0/8"
          "172.16.0.0/12"
          "192.168.0.0/16"
          "169.254.0.0/16"
          "fd00::/8"
          "fe80::/10"
        ];
      };

      # Pro and TIF, together take about 1.3GB of memory
      rpz = [
	      {
	        name = "hageziPro";
	        url = "https://cdn.jsdelivr.net/gh/hagezi/dns-blocklists@latest/rpz/pro.txt";
	      }
        {
	        name = "hageziThreatIntel_part1";
	        url = "https://cdn.jsdelivr.net/gh/hagezi/dns-blocklists@latest/rpz/tif-1.txt";
	      }
	      {
	        name = "hageziThreatIntel_part2";
	        url = "https://cdn.jsdelivr.net/gh/hagezi/dns-blocklists@latest/rpz/tif-2.txt";
	      }
      ];
      
      forward-zone = [
        {
          name = ".";
          forward-tls-upstream = "yes";
          forward-addr = [
            "1.1.1.1@853#cloudflare-dns.com"
            "1.0.0.1@853#cloudflare-dns.com"
            "2606:4700:4700::1111@853#cloudflare-dns.com"
            "2606:4700:4700::1001@853#cloudflare-dns.com"
          ];
        }
      ];
    };
  };
}

