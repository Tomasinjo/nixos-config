{ config, pkgs, lib, vars, inputs, ... }:

{

  sops.templates."renovate-secrets.json".content = builtins.toJSON {
    github_ghcr = config.sops.placeholder."ext/github_ghcr";
    dockerhub_pat = config.sops.placeholder."ext/dockerhub_pat";
  };

  services.renovate = {
    enable = true;

    package = inputs.nixpkgs-unstable.legacyPackages.${pkgs.stdenv.hostPlatform.system}.renovate;

    # needed for flake.lock maintenance
    runtimePackages = [ pkgs.nix ];

    schedule = "*-*-* 08:00:00";
    settings = {
      platform = "github";
      gitAuthor = "Renovate Bot <renovate-bot@users.noreply.github.com>";
      autodiscover = true;
      autodiscoverFilter = [ "Tomasinjo/nixos-config" ];
      baseDir = "/var/lib/renovate";
      cacheDir = "/var/cache/renovate";
      hostRules = [
        {
          matchHost = "ghcr.io";
          hostType = "docker";
          username = "tomasinjo";
          password = "{{ secrets.github_ghcr }}";
          # Avoid anonymous tag-list bursts triggering 429s, which abort the whole run
          concurrentRequestLimit = 1;
          maxRequestsPerSecond = 1;
        }
        {
          matchHost = "lscr.io";
          hostType = "docker";
          username = "tomasinjo";
          password = "{{ secrets.github_ghcr }}";
          concurrentRequestLimit = 1;
          maxRequestsPerSecond = 1;
        }
        {
          matchHost = "docker.io";
          hostType = "docker";
          username = "tomasinjo";
          password = "{{ secrets.dockerhub_pat }}";
        }
      ];
    };
    environment = {
      # use the list api instead of tag listings (ignores auth, too many requests errors)
      RENOVATE_X_DOCKER_HUB_TAGS_DISABLE = "1";
      LOG_LEVEL = "debug"; # info or debug
    };

    credentials = {
      RENOVATE_TOKEN   = config.sops.secrets."ext/github_pat_nixos".path;
      GITHUB_COM_TOKEN = config.sops.secrets."ext/github_pat_nixos".path;
      RENOVATE_SECRETS = config.sops.templates."renovate-secrets.json".path;
    };
  };
}
