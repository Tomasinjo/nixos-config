{ lib, config, pkgs, vars, ... }:

let
  oci = import ../../modules/podman/oci-framework.nix { inherit lib config pkgs vars; };
  svc = oci.service { name = "searxng"; id = 12; dir = ./.; };

in
  svc.build {
    app = svc.container {
      web = {
        host = "search";
        port = 8080;
        expose = "gatekeeper";
      };
      internet = true;  # fetching from search engines
      image = "docker.io/searxng/searxng:2026.12.4-e734a72f5";
      mounts = [ "/etc/searxng" ];
      environment = {
        SEARXNG_BASE_URL = "https://search.${vars.net.domain}/";
        SEARXNG_BIND_ADDRESS = "0.0.0.0";
      };
      secrets = {
        SEARXNG_SECRET = "apps/searxng/app/secret";
      };
      user = "";  # image runs as non-root (uid 977) by default
    };
  }
