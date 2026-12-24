{ lib, config, pkgs, vars, ... }:

let
  oci = import ../../modules/podman/oci-framework.nix { inherit lib config pkgs vars; };
  svc = oci.service { name = "forgejo"; id = 27; dir = ./.; };

  dbUser = "forgejo";
  dbName = "forgejo";

in
  svc.build {
    app = svc.container { 
      web = { 
        host = "forgejo";
        port = 3000; 
        expose = "gatekeeper";
      };
      internet = false;
      image = "codeberg.org/forgejo/forgejo:17-rootless";
      mounts = [
        "/var/lib/gitea"
      ];
      environment = {
        FORGEJO__database__DB_TYPE = "postgres";
        FORGEJO__database__HOST = "${oci.dns (svc.containerName "db")}:5432";
        FORGEJO__database__NAME = dbName;
        FORGEJO__database__USER = dbUser;
      };
      secrets = { 
        FORGEJO__database__PASSWD = "apps/forgejo/db/password";
      };
    };

    db = svc.db {
      user = dbUser;
      database = dbName;
    };
  }
