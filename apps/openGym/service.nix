{ lib, config, pkgs, vars, ... }:

let
  oci = import ../../modules/podman/oci-framework.nix { inherit lib config pkgs vars; };
  svc = oci.service { name = "opengym"; id = 50; dir = ./.; };


in
  svc.build {
    app = svc.container { 
      web = { 
        host = "opengym";
        port = 8080; 
        expose = "gatekeeper";
      };
      internet = false;
      image = "ghcr.io/duartesantos8/opengym-web:1.4.6";
      mounts = [];
      environment = {
        NGINX_PORT = "8080";
        BACKEND = svc.containerName "api";
        PORT = "3000";
        MEDIA_UPLOAD_MAX = "100m";
        RESOLVER = "10.0.50.1";
      };
      secrets = {};
      user = "";
    };

    api = svc.container {
      id = 4;
      internet = false;
      image = "ghcr.io/duartesantos8/opengym-api:1.4.6";
      mounts = [ "/data" ];
      environment = {
        PORT = "3000";
        DATA_DIR = "/data";
        RP_ID = "opengym.${vars.net.domain}";
        ORIGIN = "https://opengym.${vars.net.domain}";
        WEB_PORT = "443";
        RP_NAME = "opengym";
      };
      labels = {};
    };
  }
