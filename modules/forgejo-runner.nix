{ config, ... }:

let
  forgejoApp = config.virtualisation.oci-containers.containers."forgejo-app";

  # forgejo-runner is a native service (services.forgejo-runner): it starts the job
  # containers through the rootful podman socket, so CI jobs are ordinary ad-hoc podman
  # containers named FORGEJO-ACTIONS-TASK-*. Every job gets its own throw-away IPv4-only
  # network from podman's ad-hoc pools (10.88.0.0/16 and 10.89.0.0/16 - the pin below narrows
  # that to 10.88.0.0/16 once podman.service was restarted with it), i.e. outside the
  # oci-framework container range: zenki's nftables policy then drops everything from a job
  # except what hosts/zenki/interstack.nix allows (the instance itself), and sensei routes
  # nothing. Nothing of this survives a job, so podman-prune cannot break it.
  jobPool = "10.88.0.0/16"; # podman's default ad-hoc pool (per-network /24), pinned
in
{
  virtualisation.containers.containersConf.settings.network.default_subnet_pools = [
    { base = jobPool; size = 24; }
  ];

  services.forgejo-runner.instances.zenki = {
    enable = true;
    settings = {
      runner.labels = [ "zenki:docker://docker.io/library/node:24-bookworm" ];
      container = {
        # "" -> the runner creates a per-job network and removes it with the job container
        network = "";
        enable_ipv6 = false;
        # never expose the podman socket to job containers
        docker_host = "-";
      };
      # github.server_url inside jobs is this URL and jobs have no DNS: address forgejo-app
      # directly (same host, no traefik/gatekeeper) - allowed for jobPool in interstack.nix.
      server.connections.forgejo = {
        url = "http://${forgejoApp.labels."address.ipv4"}:3000";
        uuid = "4aefc459-3f1f-4102-8074-4eb7fe61213e"; # global runner "zenki"
      };
      # the built-in cache server listens on the host, which job containers cannot reach
      cache.enabled = false;
    };
    secrets.server.connections.forgejo.token_url = config.sops.secrets."apps/forgejo/runner/token".path;
  };
}
