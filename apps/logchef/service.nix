{ lib, config, pkgs, vars, ... }:

let
  oci = import ../../modules/podman/oci-framework.nix { inherit lib config pkgs vars; };
  svc = oci.service { name = "logchef"; id = 52; dir = ./.; };

in
  svc.build {
    app = svc.container {
      web = { 
        host = "logchef";
        port = 8125; 
        expose = "internal";
      };
      internet = false;
      image = "ghcr.io/mr-karan/logchef:v2.9.0";
      mounts = [ 
        "data:/data"
        "config/config.toml:/etc/logchef/config.toml"
        #"config/provisioning.toml:/etc/logchef/provisioning.toml"
      ];
      environment = {
        LOGCHEF_SERVER__SECURE_COOKIE = "true";
      };
      secrets = {
        LOGCHEF_AUTH__API_TOKEN_SECRET = "apps/logchef/api_token";
        LOGCHEF_AUTH__LOCAL__ADMIN_PASSWORD = "apps/logchef/admin_password";
      };
    };


  }

