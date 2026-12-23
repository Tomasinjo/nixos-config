{
  config,
  pkgs,
  lib,
  vars,
  inputs,
  ...
}:

let
  # Capture traffic to non-internal destinations, plus DNS requests to and
  # responses from sensei (both IP families) so resolved/refused results are logged.
  # bpfBase = "((not dst net 192.168.0.0/16 and not dst net ${vars.net.sensei.ipv6_prefix} and not dst net ${vars.net.zenki.containers.subnet}) or (dst host ${vars.net.sensei.ipv4DNS} and dst port 53) or (dst host ${vars.net.sensei.ipv6DNS} and dst port 53) or (src host ${vars.net.sensei.ipv4DNS} and src port 53) or (src host ${vars.net.sensei.ipv6DNS} and src port 53)) and not dst ${vars.net.sensei.ipv4_public} and not dst net 224.0.0.0/4";
  bpfBase = "((not dst net 192.168.0.0/16 and not dst net ${vars.net.sensei.ipv6_prefix} and not dst net ${vars.net.zenki.containers.subnet}) or (dst host ${vars.net.sensei.ipv4DNS} and dst port 53) or (dst host ${vars.net.sensei.ipv6DNS} and dst port 53) or (src host ${vars.net.sensei.ipv4DNS} and src port 53) or (src host ${vars.net.sensei.ipv6DNS} and src port 53)) and not dst ${vars.net.sensei.ipv4_public} and not dst net 224.0.0.0/4";
  senseiHostname = vars.net.sensei.hostname;

  # All VLAN definitions that carry a member table in net.nix.
  vlansWithMembers = lib.filterAttrs (
    _: vlan: builtins.isAttrs vlan && vlan ? members
  ) vars.net.sensei;

  # IP -> hostname entries from every VLAN member in net.nix (IPv4 + IPv6).
  memberHosts = lib.concatMap (
    vlan:
    lib.concatMap (
      member:
      lib.optionals (member ? hostname && member ? ip) [
        {
          ip = member.ip;
          hostname = member.hostname;
        }
      ]
      ++ lib.optionals (member ? hostname && member ? ipv6) [
        {
          ip = member.ipv6;
          hostname = member.hostname;
        }
      ]
    ) (lib.attrValues vlan.members)
  ) (lib.attrValues vlansWithMembers);

  # VLAN gateways and the DNS listeners belong to sensei.
  vlanAliases = lib.concatMap (
    vlan:
    lib.optionals (vlan ? ipv4 && vlan.ipv4 ? gateway) [
      {
        ip = vlan.ipv4.gateway;
        hostname = senseiHostname;
      }
    ]
    ++ lib.optionals (vlan ? ipv6 && vlan.ipv6 ? gateway) [
      {
        ip = vlan.ipv6.gateway;
        hostname = senseiHostname;
      }
    ]
  ) (lib.attrValues (lib.filterAttrs (_: vlan: builtins.isAttrs vlan) vars.net.sensei));

  extraAliases =
    lib.optionals (vars.net.sensei ? ipv4DNS) [
      {
        ip = vars.net.sensei.ipv4DNS;
        hostname = senseiHostname;
      }
    ]
    ++ lib.optionals (vars.net.sensei ? ipv6DNS) [
      {
        ip = vars.net.sensei.ipv6DNS;
        hostname = senseiHostname;
      }
    ]
    ++ lib.optionals (vars.net.zenki ? "server-vlan") (
      lib.optionals (vars.net.zenki."server-vlan" ? ipv4Address) [
        {
          ip = vars.net.zenki."server-vlan".ipv4Address;
          hostname = vars.net.zenki.hostname;
        }
      ]
      ++ lib.optionals (vars.net.zenki."server-vlan" ? ipv6Address) [
        {
          ip = vars.net.zenki."server-vlan".ipv6Address;
          hostname = vars.net.zenki.hostname;
        }
      ]
    )
    ++ lib.optionals (vars.net.zenki ? "lab-vlan") (
      lib.optionals (vars.net.zenki."lab-vlan" ? ipv4Address) [
        {
          ip = vars.net.zenki."lab-vlan".ipv4Address;
          hostname = vars.net.zenki.hostname;
        }
      ]
      ++ lib.optionals (vars.net.zenki."lab-vlan" ? ipv6Address) [
        {
          ip = vars.net.zenki."lab-vlan".ipv6Address;
          hostname = vars.net.zenki.hostname;
        }
      ]
    );

  # Podman containers are defined on zenki by oci-framework; use their
  # container names as hostnames for the static IPv4/IPv6 labels.
  getContainers = import ../../helpers/get-containers.nix { inherit inputs lib; };
  containerHosts = lib.concatLists (
    lib.mapAttrsToList (
      name: container:
      lib.optionals (container.labels ? "address.ipv4") [
        {
          ip = container.labels."address.ipv4";
          hostname = name;
        }
      ]
      ++ lib.optionals (container.labels ? "address.ipv6") [
        {
          ip = container.labels."address.ipv6";
          hostname = name;
        }
      ]
    ) (getContainers { })
  );

  hostnameByIp = lib.listToAttrs (
    map (entry: lib.nameValuePair entry.ip entry.hostname) (
      memberHosts ++ vlanAliases ++ extraAliases ++ containerHosts
    )
  );

  rawHostnameTable = pkgs.writeText "vector-suricata-hostnames-raw.csv" (
    "ip,hostname\n"
    + lib.concatStringsSep "\n" (
      lib.mapAttrsToList (ip: hostname: "${ip},${hostname}") hostnameByIp
    )
    + "\n"
  );

  # Suricata logs IPv6 addresses in fully expanded form (with leading zeroes),
  # while net.nix/oci-framework use compressed notation. Normalize every IPv6
  # entry to the same exploded form so enrichment lookups match.
  normalizeHostnameTable = pkgs.writeText "normalize-vector-hostnames.py" ''
    import csv
    import ipaddress
    import sys

    with open(sys.argv[1], newline="") as src, open(sys.argv[2], "w", newline="") as dst:
        reader = csv.DictReader(src)
        writer = csv.DictWriter(dst, fieldnames=["ip", "hostname"], lineterminator="\n")
        writer.writeheader()
        for row in reader:
            ip = row["ip"].strip()
            try:
                ip = ipaddress.ip_address(ip).exploded
            except ValueError:
                pass
            writer.writerow({"ip": ip, "hostname": row["hostname"]})
  '';

  hostnameTable = pkgs.runCommand "vector-suricata-hostnames.csv" {
    nativeBuildInputs = [ pkgs.python3 ];
  } ''
    python3 ${normalizeHostnameTable} ${rawHostnameTable} "$out"
  '';
in
{
  services.suricata = {
    enable = true;

    enabledSources = [
      "et/open" # Emerging Threats Open ruleset
      "abuse.ch/sslbl-blacklist" # SSL Blacklist
      "abuse.ch/sslbl-c2" # SSL Botnet C2
      "oisf/trafficid" # Traffic identification
      "tgreen/hunting" # Threat hunting rules
      "pawpatrules"
      "ptrules/open"
    ];

    disabledRules = [
      "re:modbus"
      "re:dnp3"
      "re:enip"
      "group:emerging-scada.rules"
      "re:Ethertype unknown"
      "group:emerging-p2p.rules" # Disables the entire ET P2P category
      "re:BitTorrent"
      "re:bittorrent"
      "re:torrent"
      "re:uTorrent"
      "re:DHT ping"
      "re:Peer_Exchange"
      "re:classtype:protocol-command-decode"
      "re:stream_event"
      "3321263" # Possible Masscan Network Service Discovery
      "2033078" # Session Traversal Utilities for NAT
      "3300317" # Potential Massive Port Scan from local Network
      "2016149" # Session Traversal Utilities for NAT
      "3301000" # DNS request to .dev
      "2057745" # DNS Query to Cloudflare Page Developer Domain (pages .dev)
      "2071627" # Observed Telegram Domain in DNS Lookup
      "2063117" # Abused Hosting Domain in DNS Lookup (azurewebsites .net)
      "3300414" # dropbox.com
      "re:classtype:policy-violation" # Potential Corporate Privacy policy-violation
      "3300315" # Potential LDAP Brute Force Attack or Scan on default port from local Network
      "2060502" # Discord Chat Service Domain in DNS Lookup
    ];

    settings = {
      vars.address-groups = {
        HOME_NET = "[192.168.0.0/16, 10.0.0.0/16]";
        EXTERNAL_NET = "!$HOME_NET";
      };

      host-mode = "router";

      af-packet = [
        {
          interface = vars.net.sensei.common-vlan.name; # vlan 10
          #bpf-filter = bpfBase;
          threads = "auto";
          cluster-id = 10;
          cluster-type = "cluster_flow";
          defrag = "yes";
          use-mmap = "yes";
          tpacket-v3 = "yes";
        }
        {
          interface = vars.net.sensei.iot-vlan.name; # vlan 30
          bpf-filter = "not port 554";
          threads = "auto";
          cluster-id = 30;
          cluster-type = "cluster_flow";
          defrag = "yes";
          use-mmap = "yes";
          tpacket-v3 = "yes";
        }
        {
          interface = vars.net.sensei.server-vlan.name; # vlan 40
          bpf-filter = "not port 51413";
          threads = "auto";
          cluster-id = 40;
          cluster-type = "cluster_flow";
          defrag = "yes";
          use-mmap = "yes";
          tpacket-v3 = "yes";
        }
      ];

      "default-log-dir" = "/var/log/suricata";

      outputs = [
        {
          fast = {
            enabled = false; # already included in eve-log
          };
        }
        {
          eve-log = {
            enabled = true;
            filetype = "unix_stream";  # "regular" to write to file
            filename = "/run/vector/eve.sock"; # filename to write to file in var/log/suricata
            community-id = true;

            types = [
              {
                alert = {
                  payload = "no"; # Set to "yes" if you need full packet hex dumps
                  payload-printable = "yes";
                  packet = "yes";
                  metadata = "yes";
                  tagged-packets = "yes";
                };
              }
              {
                http = {
                  extended = "yes";
                };
              }
              {
                dns = {};
              }
              {
              tls = {
                extended = "yes";
                };
              }
              { flow = { }; } # Connection metadata / metrics
              { drop = { }; } # Logs dropped packets (useful when moving to IPS)
              {
                stats = {
                  totals = "yes";
                  threads = "no";
                };
              }
            ];
          };
        }
      ];

      app-layer.protocols = {
        tls.enabled = "yes";
        http.enabled = "yes";
        dns.enabled = "yes";
      };
    };
  };


  users.groups.vector = {};

  users.users.vector = {
    isSystemUser = true;
    group = "vector";
    extraGroups = [ "suricata" ];
  };

  users.users.suricata.extraGroups = [ "vector" ];

  systemd.services.vector = {
    serviceConfig = {
      RuntimeDirectory = "vector";
      RuntimeDirectoryMode = "0755";
    };
    # Vector loads enrichment tables at startup; restart when the IP -> hostname
    # table changes (e.g. when containers or net.nix members are added).
    restartTriggers = [ hostnameTable ];
  };

  # Allow Suricata's sandbox to access /run/vector
  systemd.services.suricata.serviceConfig = {
    ReadWritePaths = [ "/run/vector" ];
  };

  # Lookup table for Vector enrichment: internal IP -> hostname from net.nix
  # and oci-framework containers.
  environment.etc."vector/suricata-hostnames.csv".source = hostnameTable;

  services.vector = {
    enable = true;
    settings = {
      enrichment_tables.suricata_hostnames = {
        type = "file";
        file = {
          path = "/etc/vector/suricata-hostnames.csv";
          encoding = {
            type = "csv";
            include_headers = true;
          };
        };
        schema = {
          ip = "string";
          hostname = "string";
        };
      };

      sources = {
        suricata_socket = {
          type = "socket";
          mode = "unix";
          path = "/run/vector/eve.sock";
          socket_file_mode = 438; # 0666 in decimal or 0660
        };
      };

      transforms = {
        parse_eve = {
          type = "remap";
          inputs = [ "suricata_socket" ];
          source = ''
             parsed, err = parse_json(.message)
            if err != null {
              abort
            }

            . = parsed

            # Set stream fields
            .service = "suricata"
            .host = get_hostname!()
            .event_type = to_string!(.event_type || "unknown")

            # Resolve internal source/destination IPs to hostnames from net.nix
            if exists(.src_ip) {
              src_hosts, src_err = get_enrichment_table_record("suricata_hostnames", {"ip": to_string!(.src_ip)})
              if src_err == null {
                .src_hostname = src_hosts.hostname
              }
            }
            if exists(.dest_ip) {
              dest_hosts, dest_err = get_enrichment_table_record("suricata_hostnames", {"ip": to_string!(.dest_ip)})
              if dest_err == null {
                .dest_hostname = dest_hosts.hostname
              }
            }

            # Parse timestamp into strict RFC3339 for VictoriaLogs
            if exists(.timestamp) {
              ts, err = parse_timestamp(to_string!(.timestamp), "%FT%T%.f%z")
              if err == null {
                .timestamp = ts
              }
            }

            # DNS v3 events keep rrname/rrtype inside the dns.queries array;
            # lift the first query's values into their own fields (dns.rrname, dns.rrtype)
            if .event_type == "dns" && exists(.dns.queries[0]) {
              if exists(.dns.queries[0].rrname) {
                .dns.rrname = .dns.queries[0].rrname
              }
              if exists(.dns.queries[0].rrtype) {
                .dns.rrtype = .dns.queries[0].rrtype
              }
            }

            # Helper for connection string: (src:port -> dst:port)
            conn = ""
            if exists(.src_ip) && exists(.dest_ip) {
              src = to_string!(.src_ip)
              if exists(.src_port) {
                src = src + ":" + to_string!(.src_port)
              }

              dst = to_string!(.dest_ip)
              if exists(.dest_port) {
                dst = dst + ":" + to_string!(.dest_port)
              }

              conn = " (" + src + " -> " + dst + ")"
            }

            # Construct the _msg field required by VictoriaLogs
            if .event_type == "alert" {
              ._msg = to_string!(.alert.signature || "Alert") + conn
            } else if .event_type == "dns" {
              dns_msg = "DNS " + to_string!(.dns.type || "QUERY") + " " + to_string!(.dns.rrname || "") + conn
              if .dns.type == "response" {
                if exists(.dns.rcode) {
                  dns_msg = dns_msg + " rcode=" + to_string!(.dns.rcode)
                }
                if exists(.dns.answers[0].rdata) {
                  dns_msg = dns_msg + " answer=" + to_string!(.dns.answers[0].rdata)
                }
              }
              ._msg = dns_msg
            } else if .event_type == "http" {
              ._msg = "HTTP " + to_string!(.http.http_method || "REQ") + " " + to_string!(.http.hostname || "") + to_string!(.http.url || "") + conn
            } else if .event_type == "tls" {
              sni = to_string!(.tls.sni || .tls.subject || "TLS connection")
              ._msg = "TLS " + sni + conn
            } else if .event_type == "flow" {
              ._msg = "FLOW " + to_string!(.proto || "") + conn + " [" + to_string!(.flow.state || "") + "]"
            } else if .event_type == "drop" {
              ._msg = "DROP " + to_string!(.proto || "") + conn
            } else if .event_type == "stats" {
              ._msg = "Suricata engine periodic stats"
            } else {
              ._msg = "[" + .event_type + "]" + conn
            }
          '';
        };
      };

      sinks = {
        victorialogs = {
          type = "http";
          inputs = [ "parse_eve" ];
          uri = "http://victoriametrics-app.zenki.internal:9428/insert/jsonline?_stream_fields=service,event_type,host&_time_field=timestamp";
          encoding = {
            codec = "json";
          };
          framing = {
            method = "newline_delimited";
          };
          batch = {
            max_bytes = 1048576; # Flush at 1MB batch
            timeout_secs = 1;     # Or every 1 second
          };
        };
      };
    };
  };

  # Ensure Vector starts before Suricata so the socket is ready
  systemd.services.suricata.after = [ "vector.service" ];
  systemd.services.suricata.wants = [ "vector.service" ];
}
