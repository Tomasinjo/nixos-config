{ lib, pkgs, vars, ... }:

{
  virtualisation.oci-containers.backend = "podman";

  virtualisation = {
    podman = {
      enable = true;
      autoPrune.enable = true;
      dockerSocket.enable = true; # creates /var/run/docker.sock, symlinked from podman.sock.
      defaultNetwork.settings = {
        default_subnet = vars.net.zenki.containers.subnet;
        # containers query sensei unbound directly, no Podman/aardvark DNS proxy
        dns_enabled = false;
      };
    };
    containers = {
      enable = true;
      containersConf.settings = {
        containers = {
          log_driver = "journald";
        };
        network = {
          # competely disable any fw rules by netavark
          # zenki nftables ruleset and sensei own all container network policy
          # mkForce overrides the nixos podman module default "nftables"
          firewall_driver = lib.mkForce "none";
        };
      };
      # Base `storage.settings` is a shared drop-in read by both rootful and
      # rootless podman; /home/tom/containers is root-owned, so pin rootful
      # only and let rootless keep its default ~/.local/share/containers store.
      storage.rootful.settings.storage = {
        driver = "overlay";
        graphroot = "/home/tom/containers/storage";
        runroot = "/run/containers/storage";
      };
      # Podman 6 dropped the V1 registries.conf format; the old
      # virtualisation.containers.registries.search option is gone.
      # Restore unqualified-name resolution against Docker Hub
      # (e.g. `podman pull freikin/dawarich`).
      registries.settings = {
        unqualified-search-registries = [ "docker.io" ];
      };
    };
  };

  environment.systemPackages = [ pkgs.podman-compose pkgs.ctop ];

  users = {
    users.${vars.containerUser.name} = {
      isSystemUser = true;
      group = vars.containerUser.name;
      uid = vars.containerUser.uid;
    };
    groups.${vars.containerUser.name} = {
      gid = vars.containerUser.gid;
    };

    users.${vars.username}.extraGroups = [
      vars.containerUser.name
      "podman" # remove?
    ];
  };

  boot.kernel.sysctl."kernel.perf_event_paranoid" = 0;  # CAP_MON requires this, frigate container  

  imports = [
    ./network.nix
    ./backup-daily-weekly.nix
    ./backup-quarterly.nix
    ./deploy.nix
    ./get_networks.nix
    ../../apps/arrs/jellyfin/service.nix
    ../../apps/arrs/pinchflat/service.nix
    ../../apps/arrs/prowlarr/service.nix
    ../../apps/arrs/qbittorrent/service.nix
    ../../apps/arrs/radarr/service.nix
    ../../apps/arrs/sonarr/service.nix
    ../../apps/blog/umami/service.nix
    ../../apps/blog/web_server/service.nix
    ../../apps/dawarich/service.nix
#    ../../apps/fafi/lightdash/service.nix
    ../../apps/fafi/metabase/service.nix
    ../../apps/fafi/nocodb/service.nix
    ../../apps/frigate/service.nix
    ../../apps/grocy/service.nix
    ../../apps/ha/appdaemon/service.nix
    ../../apps/ha/esphome/service.nix
    ../../apps/ha/home_assistant/service.nix
    ../../apps/ha/music_assistant/service.nix
    ../../apps/immich/service.nix
    ../../apps/jupyter/service.nix
    ../../apps/llm/comfyui/service.nix
    ../../apps/cloud/opencloud/service.nix
    ../../apps/cloud/euro-office/service.nix
    ../../apps/paperless/service.nix
    ../../apps/pgadmin/service.nix
    ../../apps/teslamate/service.nix
    ../../apps/traefik/service.nix
    ../../apps/dockerproxy/service.nix
    ../../apps/trilium/service.nix
    ../../apps/unifi/service.nix
    ../../apps/vaultwarden/service.nix
    ../../apps/victorialogs/service.nix
    ../../apps/kiwix/service.nix
    ../../apps/grafana/service.nix
    ../../apps/glance/service.nix
    ../../apps/nitter/service.nix
    ../../apps/searxng/service.nix
    ../../apps/llm/hermes/service.nix
    #../../apps/llm/dr_sre/service.nix
    ../../apps/mealie/service.nix
    ../../apps/fatracker-ng/service.nix
    ../../apps/llm/hindsight/service.nix
    ../../apps/llm/strata/service.nix
    ../../apps/full_control/service.nix
    ../../apps/logchef/service.nix
    ../../apps/forgejo/service.nix
  ];
}
