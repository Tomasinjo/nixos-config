{ lib, config, pkgs, vars, ... }:

let
  oci = import ../../../modules/podman/oci-framework.nix { inherit lib config pkgs vars; };

  svc = oci.service { name = "hindsight"; id = 48; dir = ./.; };

  dbUser = "hindsight";
  dbName = "hindsight";

in
  svc.build {
    app = svc.container { 
      web = { 
        host = "hindsight";
        port = 9999;   # 8888 is API 
        expose = "internal";
      };
      internet = true;  # inference provider
      image = "images.hindsight.ai/hindsight:1.3.1";
      mounts = [];
      environment = {
        HINDSIGHT_API_LLM_PROVIDER = "zai";
      };
      secrets = { 
        HINDSIGHT_API_LLM_API_KEY = "ext/glm_api_key";
        HINDSIGHT_API_DATABASE_URL = "apps/hindsight/db/url";
      };
      user = ""; # fails with OSError: PermissionError at /app/.cache when downloading hindsight-ai/hs-rerank-1.
    };

    db = svc.container {
      id = 3;
      internet = false;
      image = "pgvector/pgvector:pg18";
      mounts = [ "/var/lib/postgresql/18/docker" ];
      environment = {
        POSTGRES_USER = "hindsight";
        POSTGRES_DB = "hindsight";
      };
      secrets = { 
        POSTGRES_PASSWORD = "apps/hindsight/db/password";
      };
    };
  }