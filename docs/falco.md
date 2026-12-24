# Falco runtime security (zenki + sensei)

Falco runs on **zenki** (host + all Podman containers) and **sensei** (host only) using the
modern eBPF probe built into nixpkgs' `falco` package. No kernel module or legacy eBPF probe
is used, and no rules are downloaded at runtime.

Configuration lives in:

- `modules/falco.nix` — generic module: Falco settings, common rules and container rules.
- `hosts/zenki/falco.nix` — container lateral-movement rules generated from
  `hosts/zenki/interstack.nix` and the static container IP labels in `oci-framework.nix`.
- `modules/vector.nix` — parses Falco's JSON journal lines into searchable fields.
- `hosts/zenki/configuration.nix` and `hosts/sensei/configuration.nix` — enable the module.

## Threat coverage

| Threat | Detection |
|---|---|
| Malicious container image update | Stock `Drop and execute new binary in container` (executable from writable overlay layer), plus custom `Container running undeclared image` (repository not in the images declared in NixOS) and `Undeclared container running`. A compromised image that keeps the same repository/tag is **not** distinguishable by syscall monitoring alone; pair this with pinned tags/digests, Renovate review and image scanning. |
| Lateral movement between containers | `Container connected outside declared container policy` compares every `connect()` destination IP with the *same* `interStack` peer list used by zenki's nftables rules (same-stack `/24` and `/80` subnets are allowed, cross-stack only explicit peer edges). Port/protocol enforcement stays in nftables; Falco matches peers by IP because connect-event port fields produce noisy/misleading values for IPv4-mapped IPv6 sockets and benign UDP/DNS probes (ports 53/65535). Also `Container connected to host`, `Container connected to host bridge gateway` and `Network tool spawned in container`. nftables still drops the traffic; Falco records the attempt with source container, destination, process and command. |
| Escape to host | Stock `Linux Kernel Module Injection Detected`, `Detect release_agent File Container Escapes`, `Debugfs Launched in Privileged Container`, `PTRACE attached to process`; custom `Container accessed container runtime socket` (except `dockerproxy-app`), `Container uses host namespace or privileged mode`, `Container escape primitive attempted` (mount/pivot_root/setns/unshare with CAP_SYS_ADMIN) and `Container wrote host escape vector` (release_agent, sysrq-trigger, core_pattern, modprobe, cgroup, `/proc/1/root`). |
| Malicious Nix package | `Nix build wrote protected host path` and `Nix build read protected host file` track processes descended from `nix-daemon`; `Nix store modified outside Nix daemon`; `Host process executed from temporary directory`. This catches a package/build escaping its sandbox to touch `/etc`, `/root`, `/home`, `/boot`, `/run/secrets`, `/var/lib`, or read credentials. Nix package provenance/content itself is not verified by Falco. |

Other stock rules remain enabled (`priority = info`, except the noisy `System user interactive`
rule), covering sensitive-file reads, log truncation, credential searches, ptrace, memfd
execution, `/dev/shm`, etc.

## Logging and Vector integration

Falco writes JSON alerts and internal logs to stdout; systemd stores them in the journal under
`falco.service`. `modules/vector.nix` (`parse_falco` remap transform) parses each line and ships
it to VictoriaLogs with `service=falco` and `source_type=falco`.

Searchable fields include:

- `falco_rule`, `falco_priority`, `falco_output`, `falco_source`, `falco_tags`, `falco_time`
- `container_name`, `container_image`, `proc_name`, `proc_command`, `user_name`, `fd_name`
- `falco_fields` (full `output_fields` object from Falco), `falco_raw` (original JSON line)
- `host`, `_SYSTEMD_UNIT`

All `NOTICE`+ rules and the hourly `Falco internal: metrics snapshot` rule (event drops, CPU,
memory, rule counters) are logged. Non-alert Falco startup/errors are logged as `event_type=log`.

Examples in VictoriaLogs / Logchef:

```
service:falco
service:falco falco_priority:Critical
service:falco container_name:qbittorrent-app
service:falco falco_rule:*escape*
```

## Alerting

Falco alerts are in VictoriaLogs (`service=falco`, `source_type=falco`), so Grafana/Logchef can
query or alert on `falco_priority` and rule name. Notification delivery is intentionally left to
external components outside this repository.

## Operations and tuning

```bash
systemctl status falco vector
journalctl -u falco -f
falco -c /etc/falco/falco.yaml --list       # loaded rules
falco -c /etc/falco/falco.yaml --dry-run    # config/rule check
```

The container plugin on zenki is configured explicitly for rootful Podman at
`/run/podman/podman.sock` (Docker/containerd engines disabled so the `/run/docker.sock` symlink
is not treated as a second engine). A new `Podman` runtime socket location requires updating
`services.falco.settings.plugins` in `modules/falco.nix`.

To tune false positives, add a `"70-tuning"` rule file (the NixOS module validates rules at build
time) using stock override macros such as `user_known_*`, or edit the allowed lists in
`modules/falco.nix` / `hosts/zenki/falco.nix`. Keep `hosts/zenki/interstack.nix` as the single
source for the nftables allow-list and the Falco lateral-movement rule.

Performance: the modern eBPF ring buffer is set to `buf_size_preset = 6`, the container plugin
reads metadata from the Podman socket, and `rule_matching = all` avoids stock rules shadowing
custom rules. Watch the hourly metrics snapshot for `n_drops`; raise `buf_size_preset` if events
are dropped.
