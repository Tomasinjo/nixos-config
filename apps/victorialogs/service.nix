{ lib, config, pkgs, vars, ... }:

let
  oci = import ../../modules/podman/oci-framework.nix { inherit lib config pkgs vars; };
  svc = oci.service { name = "victoriametrics"; id = 37; dir = ./.; };

in
  svc.build {
    victorialogs = svc.container {
      internet = false;
      image = "docker.io/victoriametrics/victoria-logs:v1.55.0";
      mounts = [ "/victoria-logs-data" ];
      cmd = [
        "-storageDataPath=victoria-logs-data"
      ];
    };

    app = svc.container {
      web = { 
        host = "logs";
        port = 8125; 
        expose = "internal";
      };
      internet = false;
      image = "ghcr.io/mr-karan/logchef:v2.8.3";
      mounts = [ "/data" ];
      environment = {
        LOGCHEF_SERVER__SECURE_COOKIE = "true";
      };
      secrets = {
        LOGCHEF_AUTH__API_TOKEN_SECRET = "";
        LOGCHEF_AUTH__LOCAL__ADMIN_PASSWORD = "";
        LOGCHEF_CH_PASSWORD = "";
      };
    };


  }
