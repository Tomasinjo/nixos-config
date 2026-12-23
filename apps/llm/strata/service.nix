{ lib, config, pkgs, vars, ... }:

let
  oci = import ../../../modules/podman/oci-framework.nix { inherit lib config pkgs vars; };
  svc = oci.service { name = "strata"; id = 49; dir = ./.; };

  # added lazy_load to app-data/config/strata/run-defaults.json

in
  svc.build {
    app = svc.container {
      web = { 
        host = "strata";
        port = 8080; 
        expose = "internal";
      };
      internet = true;
      image = "ghcr.io/niko1221/strata:0.2.41-cuda13";
      mounts = [ "/data" ];
      environment = {
        FAMILY = "qwen4-35b-a3b";
        MODEL = "UD-IQ4_XS";
        STRATA_SET = "idle-unload=3600";
        VISION = "off"; # has to be off so lazy_load works. Monitor https://github.com/Niko1221/Strata/pull/9115
        PARALLEL = "1"; # less system ram
      };
      secrets = {
        API_KEY = "apps/strata/app/api_key";
      };
      hardware = [ "cuda" ];
      user = "";  # image runs as root; needs memlock (RAM pinning) and the GPU
      extraOptions = [
        "--shm-size=2g"
        "--ulimit=memlock=-1:-1"
        "--stop-timeout=120"
      ];
    };
  }
