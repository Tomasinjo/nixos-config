{ config, lib, pkgs, vars, ... }:

let
  interStack = import ./interstack.nix;
  containers = config.virtualisation.oci-containers.containers;

  ip4 = name: containers.${name}.labels."address.ipv4";
  ip6 = name: containers.${name}.labels."address.ipv6";

  # Same stack (same serviceId / L2 subnet) is allowed by the zenki nftables
  # policy. Derive the /24 and /80 prefixes from each container's static IP.
  sameStackAllowed = lib.concatMapStringsSep " or\n    " (
    name:
    let
      c = containers.${name};
      o = lib.splitString "." c.labels."address.ipv4";
      net4 = "${builtins.elemAt o 0}.${builtins.elemAt o 1}.${builtins.elemAt o 2}.0/24";
      p6 = builtins.head (lib.splitString "::" c.labels."address.ipv6");
      net6 = "${p6}::/80";
    in
    ''(container.name = "${name}" and fd.snet in ("${net4}", "${net6}"))''
  ) (builtins.attrNames containers);

  # Cross-stack peers explicitly allowed in hosts/zenki/interstack.nix.
  # Entries whose `from` is a CIDR are only considered when they carry falcoFrom (a
  # condition fragment recognising the ad-hoc source, e.g. the forgejo-runner job
  # containers); a CIDR drop without it has no Falco counterpart.
  # Match on peer IP only: nftables enforces the TCP port allow-list, while
  # Falco's connect-event port/l4proto fields are unreliable for IPv4-mapped
  # IPv6 sockets and benign UDP/DNS/connect probes (ports 53/65535).
  interStackAllowed = lib.concatMap (
    r:
    let
      to = r.to or null;
      from = r.falcoFrom or ''container.name = "${r.from}"'';
    in
    if to == null then
      [ ''(${from})'' ]
    else
      [ ''(${from} and fd.sip in ("${ip4 to}", "${ip6 to}"))'' ]
  ) (lib.filter (r: r ? falcoFrom || !lib.hasInfix "/" r.from) interStack);

  gateways = lib.unique (
    lib.concatMap (
      c:
      let
        o = lib.splitString "." c.labels."address.ipv4";
        p6 = builtins.head (lib.splitString "::" c.labels."address.ipv6");
      in
      [
        "${builtins.elemAt o 0}.${builtins.elemAt o 1}.${builtins.elemAt o 2}.1"
        "${p6}::1"
      ]
    ) (lib.attrValues containers)
  );

  gatewayList = lib.concatStringsSep ", " (map (ip: ''"${ip}"'') gateways);
in
{
  services.falco.rules."60-zenki-container-policy" = [
    {
      rule = "Container connected outside declared container policy";
      desc = "A container connected to another container address not allowed by the interStack/same-stack peer policy in hosts/zenki/interstack.nix and hosts/zenki/networking.nix. Port-level enforcement remains in nftables; Falco matches allowed peers by IP to avoid false positives from UDP/DNS probes and IPv4-mapped IPv6 sockets.";
      condition = ''
        evt.type = connect and container and container.name != host and
        fd.typechar in (4, 6) and
        fd.snet in ("${vars.net.zenki.containers.subnet}",
                    "${vars.net.zenki.containers.subnet6}") and
        not (
          ${sameStackAllowed} or
          ${lib.concatStringsSep " or\n    " interStackAllowed}
        )
      '';
      output = "Container connected outside declared container policy (container=%container.name dest=%fd.sip:%fd.sport process=%proc.name command=%proc.cmdline)";
      priority = "WARNING";
      tags = [ "container" "network" "lateral_movement" "mitre_discovery" ];
    }
    {
      rule = "Container connected to host";
      desc = "A container attempted to connect to a zenki host management/server address. Containers are not supposed to reach host services directly.";
      condition = ''
        evt.type = connect and container and container.name != host and
        fd.typechar in (4, 6) and
        fd.sip in ("${vars.net.zenki.server-vlan.ipv4Address}",
                   "${vars.net.zenki.server-vlan.ipv6Address}",
                   "${vars.net.zenki.lab-vlan.ipv4Address}",
                   "${vars.net.zenki.lab-vlan.ipv6Address}")
      '';
      output = "Container connected to host address (container=%container.name dest=%fd.sip:%fd.sport process=%proc.name command=%proc.cmdline)";
      priority = "WARNING";
      tags = [ "container" "network" "escape" "lateral_movement" ];
    }
    {
      rule = "Container connected to host bridge gateway";
      desc = "A container attempted to connect to the Podman bridge gateway address on zenki (host side of its container network).";
      condition = ''
        evt.type = connect and container and container.name != host and
        fd.typechar in (4, 6) and
        fd.sip in (${gatewayList})
      '';
      output = "Container connected to host bridge gateway (container=%container.name dest=%fd.sip:%fd.sport process=%proc.name command=%proc.cmdline)";
      priority = "WARNING";
      tags = [ "container" "network" "escape" ];
    }
  ];
}
