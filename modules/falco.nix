{ config, lib, pkgs, vars, ... }:

let
  cfg = config.modules.falco;

  containers = config.virtualisation.oci-containers.containers;
  containerNames = builtins.attrNames containers;

  # Strip tag/digest and normalize registry forms so Falco's
  # container.image.repository matches regardless of whether the runtime
  # reports docker.io/library/foo or foo.
  isRegistry = seg: lib.hasInfix "." seg || lib.hasInfix ":" seg || seg == "localhost";

  imageRepository = image:
    let
      noDigest = lib.head (lib.splitString "@" image);
      parts = lib.splitString "/" noDigest;
      last = lib.last parts;
      lastNoTag = lib.head (lib.splitString ":" last);
    in
      lib.concatStringsSep "/" (lib.init parts ++ [ lastNoTag ]);

  imageVariants = repo:
    let
      segs = lib.splitString "/" repo;
      first = lib.head segs;
      hasRegistry = isRegistry first;
      canonical =
        if hasRegistry then repo
        else if builtins.length segs > 1 then "docker.io/${repo}"
        else "docker.io/library/${repo}";
      withoutDocker = lib.removePrefix "docker.io/" canonical;
      withoutLibrary = lib.removePrefix "docker.io/library/" canonical;
      withoutRegistry =
        if hasRegistry && builtins.length segs > 2 then
          lib.concatStringsSep "/" (lib.tail segs)
        else null;
    in
      lib.filter (x: x != null) (lib.unique [ repo canonical withoutDocker withoutLibrary withoutRegistry ]);

  declaredImageRepos = lib.unique (
    lib.concatMap (c: imageVariants (imageRepository c.image)) (lib.attrValues containers)
  );

  # forgejo-runner job containers are created ad hoc by the runner (native service, rootful
  # podman socket) and named FORGEJO-ACTIONS-TASK-* by it. They run the docker:// images of
  # the runner labels, which are not oci-containers: they are exempted from the
  # undeclared-container/image rules only while running exactly those images.
  runnerJobImages = lib.unique (
    lib.concatMap (label:
      let m = builtins.match "[^:]+:docker://([^?]+).*" label;
      in lib.optionals (m != null) (imageVariants (imageRepository (builtins.head m)))
    ) (lib.concatMap (i: i.settings.runner.labels)
         (lib.filter (i: i.enable) (builtins.attrValues config.services.forgejo-runner.instances)))
  );

  runnerJob =
    if runnerJobImages == [ ] then ''container.name = ""''
    else ''(container.name startswith "FORGEJO-ACTIONS-TASK-" and container.image.repository in (runner_job_images))'';

  commonRules = [
    {
      rule = "Nix build wrote protected host path";
      desc = "A process descended from nix-daemon attempted to write outside the build sandbox to a protected host path.";
      condition = ''
        evt.type in (open, openat, openat2) and evt.is_open_write=true and
        proc.aname in (nix-daemon) and
        (fd.name startswith /etc/ or fd.name startswith /root/ or
         fd.name startswith /home/ or fd.name startswith /boot/ or
         fd.name startswith /run/secrets/ or fd.name startswith /var/lib/ or
         fd.name startswith /usr/ or fd.name startswith /opt/ or
         fd.name startswith /srv/)
      '';
      output = "Nix build attempted to write a protected host path (file=%fd.name process=%proc.name command=%proc.cmdline parent=%proc.pname evt=%evt.type)";
      priority = "CRITICAL";
      tags = [ "host" "nix" "package" "filesystem" "mitre_defense_evasion" ];
    }
    {
      rule = "Nix build read protected host file";
      desc = "A process descended from nix-daemon attempted to read host credentials or secrets.";
      condition = ''
        evt.type in (open, openat, openat2) and evt.is_open_read=true and
        proc.aname in (nix-daemon) and
        (fd.name = /etc/shadow or fd.name = /etc/gshadow or
         fd.name startswith /run/secrets/ or
         fd.name startswith /root/.ssh/ or fd.name startswith /root/.gnupg/ or
         fd.name startswith /home/tom/.ssh/ or fd.name startswith /home/tom/.gnupg/)
      '';
      output = "Nix build attempted to read a protected host file (file=%fd.name process=%proc.name command=%proc.cmdline parent=%proc.pname evt=%evt.type)";
      priority = "CRITICAL";
      tags = [ "host" "nix" "package" "credential_access" ];
    }
    {
      rule = "Nix store modified outside Nix daemon";
      desc = "A process not belonging to the Nix daemon/tooling attempted to write into /nix/store.";
      condition = ''
        evt.type in (open, openat, openat2) and evt.is_open_write=true and
        fd.name startswith /nix/store/ and
        not proc.name in (nix-daemon, nix, nix-store, nix-build, nix-collect-garbage, nixos-rebuild) and
        not proc.aname in (nix-daemon, nix, nix-store, nix-build, nix-collect-garbage, nixos-rebuild)
      '';
      output = "Nix store write outside Nix tooling (file=%fd.name process=%proc.name command=%proc.cmdline parent=%proc.pname user=%user.name)";
      priority = "WARNING";
      tags = [ "host" "nix" "package" "filesystem" ];
    }
    {
      rule = "Host process executed from temporary directory";
      desc = "A host process executed a binary from /tmp, /var/tmp or /dev/shm, a common malware staging location.";
      condition = ''
        spawned_process and container.id = host and
        (proc.exe startswith /tmp/ or proc.exe startswith /var/tmp/ or
         proc.exe startswith /dev/shm/)
      '';
      output = "Host process executed from temporary path (exe=%proc.exe command=%proc.cmdline parent=%proc.pname uid=%user.uid user=%user.name)";
      priority = "WARNING";
      tags = [ "host" "process" "filesystem" "mitre_execution" ];
    }
    {
      rule = "Sensitive host credential file modified";
      desc = "A process outside NixOS/sops/user-management tooling wrote a host credential file.";
      condition = ''
        evt.type in (open, openat, openat2) and evt.is_open_write=true and
        (fd.name = /etc/shadow or fd.name = /etc/gshadow or
         fd.name = /etc/passwd or fd.name startswith /etc/sudoers or
         fd.name startswith /root/.ssh/ or fd.name endswith /authorized_keys or
         fd.name startswith /run/secrets/) and
        not proc.name in (passwd, chpasswd, shadowconfig, useradd, usermod, groupadd, groupmod, vipw, vigr, ssh-keygen, ssh-copy-id, update-users-gr, sops-install-sec, nixos-rebuild, switch-to-confi, activate) and
        not proc.aname in (nixos-rebuild, switch-to-confi, sops-install-sec, update-users-gr, update-users-groups)
      '';
      output = "Sensitive host credential file modified (file=%fd.name process=%proc.name command=%proc.cmdline parent=%proc.pname user=%user.name)";
      priority = "CRITICAL";
      tags = [ "host" "credential" "filesystem" "mitre_persistence" ];
    }
  ];

  containerRules = [
    {
      list = "declared_containers";
      items = containerNames;
    }
    {
      list = "declared_container_images";
      items = declaredImageRepos;
    }
    {
      list = "allowed_runtime_socket_containers";
      items = [ "dockerproxy-app" ];
    }
  ]
  ++ lib.optionals (runnerJobImages != [ ]) [
    {
      list = "runner_job_images";
      items = runnerJobImages;
    }
  ]
  ++ [
    {
      rule = "Undeclared container running";
      desc = "A process ran in a container whose name is not declared in NixOS oci-containers configuration.";
      condition = ''
        spawned_process and container and
        container.name != host and
        not container.name in ("", "<NA>", "N/A") and
        not container.name in (declared_containers) and
        not ${runnerJob}
      '';
      output = "Undeclared container executed a process (container=%container.name image=%container.image.repository process=%proc.name command=%proc.cmdline)";
      priority = "CRITICAL";
      tags = [ "container" "image" "process" "mitre_persistence" ];
    }
    {
      rule = "Container running undeclared image";
      desc = "A container is running an image repository not declared in NixOS oci-containers configuration. This catches rogue containers or a container replaced with an unexpected image.";
      condition = ''
        spawned_process and container and
        container.image.repository exists and container.image.repository != "" and
        not container.image.repository in (declared_container_images) and
        not ${runnerJob}
      '';
      output = "Container running undeclared image (container=%container.name image=%container.image.repository image_id=%container.image.id process=%proc.name command=%proc.cmdline)";
      priority = "CRITICAL";
      tags = [ "container" "image" "supply_chain" "mitre_persistence" ];
    }
    {
      rule = "Container accessed container runtime socket";
      desc = "A container process opened or connected to the Podman/Docker runtime socket, a common container escape and lateral movement path.";
      condition = ''
        evt.type in (open, openat, openat2, connect) and container and
        (fd.name contains podman.sock or fd.name contains docker.sock) and
        not container.name in (allowed_runtime_socket_containers)
      '';
      output = "Container accessed container runtime socket (container=%container.name socket=%fd.name process=%proc.name command=%proc.cmdline)";
      priority = "CRITICAL";
      tags = [ "container" "escape" "network" "mitre_privilege_escalation" ];
    }
    {
      rule = "Container uses host namespace or privileged mode";
      desc = "A container process is running with host PID/network/IPC namespaces or privileged mode, which weakens container isolation and enables host escape.";
      condition = ''
        spawned_process and container and
        (container.host_pid=true or container.host_network=true or
         container.host_ipc=true or container.privileged=true)
      '';
      output = "Container uses host namespace or privileged mode (container=%container.name image=%container.image.repository host_pid=%container.host_pid host_network=%container.host_network host_ipc=%container.host_ipc privileged=%container.privileged process=%proc.name command=%proc.cmdline)";
      priority = "CRITICAL";
      tags = [ "container" "escape" "privileged" "mitre_privilege_escalation" ];
    }
    {
      rule = "Container escape primitive attempted";
      desc = "A container process attempted mount/namespace primitives with CAP_SYS_ADMIN or pivot_root/setns, which can be used to break out of the container.";
      condition = ''
        evt.type in (mount, umount2, pivot_root, setns, unshare) and container and
        not proc.name in (runc, crun, conmon) and
        (thread.cap_effective contains CAP_SYS_ADMIN or evt.type in (pivot_root, setns))
      '';
      output = "Container escape primitive attempted (container=%container.name evt=%evt.type process=%proc.name command=%proc.cmdline caps=%thread.cap_effective target=%evt.arg.target)";
      priority = "CRITICAL";
      tags = [ "container" "escape" "mitre_privilege_escalation" ];
    }
    {
      rule = "Container wrote host escape vector";
      desc = "A container process attempted to write a host escape or persistence path (release_agent, sysrq-trigger, core_pattern, modprobe, cgroup, host /proc/1/root).";
      condition = ''
        evt.type in (open, openat, openat2) and evt.is_open_write=true and container and
        (fd.name endswith /release_agent or
         fd.name = /proc/sysrq-trigger or
         fd.name = /proc/sys/kernel/core_pattern or
         fd.name = /proc/sys/kernel/modprobe or
         fd.name startswith /sys/fs/cgroup/ or
         fd.name startswith /proc/1/root/ or fd.name = /proc/1/root)
      '';
      output = "Container wrote host escape vector (container=%container.name file=%fd.name process=%proc.name command=%proc.cmdline)";
      priority = "CRITICAL";
      tags = [ "container" "escape" "filesystem" "mitre_privilege_escalation" ];
    }
    {
      rule = "Network tool spawned in container";
      desc = "A high-risk network or remote-access tool was spawned inside a container, often used for lateral movement or reverse shells.";
      condition = ''
        spawned_process and container and
        proc.name in (nc, ncat, netcat, socat, telnet, ssh, scp, sftp, nmap, masscan) and
        not proc.pname in (runc, crun, conmon, systemd)
      '';
      output = "Network tool spawned in container (container=%container.name process=%proc.name command=%proc.cmdline parent=%proc.pname image=%container.image.repository)";
      priority = "WARNING";
      tags = [ "container" "lateral_movement" "network" "mitre_execution" ];
    }
  ];


in
{
  options.modules.falco = {
    enable = lib.mkEnableOption "Falco runtime security monitoring (host + optional Podman containers)";

    enablePodman = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Configure the Falco container plugin for rootful Podman and load container-specific rules.";
    };

  };

  config = lib.mkIf cfg.enable {
    services.falco = {
      enable = true;

      settings = {
        priority = "info";
        json_output = true;
        json_include_output_property = true;
        json_include_output_fields_property = true;
        json_include_tags_property = true;
        time_format_iso_8601 = true;
        rule_matching = "all";
        buffered_outputs = false;

        # Suppress the one stock INFO rule; metrics/internal logs at INFO stay visible.
        rules = [
          { disable.rule = "System user interactive"; }
        ];

        append_output = [
          { suggested_output = true; }
          {
            extra_fields = [
              { container_name = "%container.name"; }
              { container_image = "%container.image.repository"; }
              { container_image_id = "%container.image.id"; }
              { process = "%proc.name"; }
              { command = "%proc.cmdline"; }
              { user = "%user.name"; }
              { file = "%fd.name"; }
            ];
          }
        ];

        engine.modern_ebpf = {
          # Busy multi-container host; raise the ring buffer above the default 4.
          buf_size_preset = lib.mkDefault 6;
          drop_failed_exit = false;
        };

        metrics = {
          enabled = true;
          interval = "1h";
          output_rule = true;
          rules_counters_enabled = true;
          resource_utilization_enabled = true;
          state_counters_enabled = true;
          kernel_event_counters_enabled = true;
        };

        # The container plugin only talks to the rootful Podman socket on zenki.
        # Explicitly disable Docker/containerd/etc so the /run/docker.sock
        # symlink is not also treated as a separate Docker engine.
        plugins = lib.mkForce [
          {
            name = "container";
            library_path = "${pkgs.falco}/share/falco/plugins/libcontainer.so";
            init_config = {
              label_max_len = 100;
              with_size = false;
              engine_timeout = 10;
              engines = {
                docker.enabled = false;
                podman = {
                  enabled = cfg.enablePodman;
                  sockets = [ "/run/podman/podman.sock" ];
                };
                containerd.enabled = false;
                cri.enabled = false;
                lxc.enabled = false;
                libvirt_lxc.enabled = false;
                bpm.enabled = false;
              };
            };
          }
        ];

        stdout_output.enabled = true;
        syslog_output.enabled = false;
      };

      rules =
        {
          "50-common" = commonRules;
        }
        // lib.optionalAttrs cfg.enablePodman {
          "55-containers" = containerRules;
        };
    };
  };
}
