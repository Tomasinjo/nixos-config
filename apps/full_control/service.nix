{ lib, config, pkgs, vars, ... }:

let
  oci = import ../../modules/podman/oci-framework.nix { inherit lib config pkgs vars; };
  svc = oci.service { name = "full_control"; id = 51; dir = ./.; };


in
  svc.build {
    app = svc.container {
      web = { 
        host = "fullcontrol";
        port = 8080; 
        expose = "gatekeeper";
      };
      internet = false;
      image = "joseluisq/static-web-server:2.44.3";
      mounts = [
        "config.toml:/etc/config.toml"
      ];
      extraMounts = [
        "/hoarder-data/media/full_control:/var/www/full_control"
      ];
      environment = {
        SERVER_CONFIG_FILE = "/etc/config.toml";
      };
      labels = {};
    };
  }

