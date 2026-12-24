[
    { from = "traefik-app"; to = null; }
    { from = "traefik-gatekeeper"; to = "opencloud-app"; port = 9200; }
    { from = "traefik-gatekeeper"; to = "immich-app"; port = 2283; }
    { from = "traefik-gatekeeper"; to = "mealie-app"; port = 9000; }
    { from = "prowlarr-app"; to = "radarr-app"; port = 7878; }
    { from = "radarr-app"; to = "prowlarr-app"; port = 9696; }
    { from = "prowlarr-app"; to = "sonarr-app"; port = 8989; }
    { from = "sonarr-app"; to = "prowlarr-app"; port = 9696; }
    { from = "radarr-app"; to = "qbittorrent-app"; port = 8888; }
    { from = "sonarr-app"; to = "qbittorrent-app"; port = 8888; }
    { from = "dawarich-app"; to = "immich-app"; port = 2283; }
    { from = "frigate-app"; to = "home-assistant-mqtt"; port = 1883; }
    { from = "home-assistant-app"; to = "frigate-app"; port = 5000; }
    { from = "grafana-app"; to = "victoriametrics-app"; port = 9428; }
    { from = "logchef-app"; to = "victoriametrics-app"; port = 9428; }
    { from = "appdaemon-app"; to = "home-assistant-app"; port = 8123; }
    { from = "appdaemon-app"; to = "home-assistant-mqtt"; port = 1883; }
    { from = "teslamate-app"; to = "home-assistant-mqtt"; port = 1883; }
    { from = "home-assistant-app"; to = "music-assistant-app"; port = 8095; }
    { from = "music-assistant-app"; to = "home-assistant-app"; port = 8123; }  # TTS
    { from = "music-assistant-app"; to = "jellyfin-app"; port = 8096; }
    { from = "metabase-app"; to = "nocodb-db"; port = 5432; }
    { from = "jupyter-app"; to = "nocodb-db"; port = 5432; }
    { from = "pgadmin-app"; to = "nocodb-db"; port = 5432; }
    { from = "pgadmin-app"; to = "home-assistant-db"; port = 5432; }
    { from = "opencloud-app"; to = "traefik-app"; port = 443; }  # oidc, see OC service.nix
    { from = "euro-office-app"; to = "opencloud-app"; port = 9300; }
    { from = "hermes-app"; to = "fatracker-ng-app"; port = 8000; }  # MCP
    #    { from = "dr_sre-app"; to = "victoriametrics-app"; port = 9428; }
    { from = "grafana-app"; to = "fatracker-ng-db"; port = 5432; }
    { from = "pgadmin-app"; to = "fatracker-ng-db"; port = 5432; }
    { from = "glance-app"; to = "dockerproxy-app"; port = 2375; }
    { from = "hermes-app"; to = "grocy-app"; port = 80; }
    { from = "hermes-app"; to = "grocy-b2g"; port = 8000; }
    { from = "grocy-b2g"; to = "hermes-app"; port = 8644; } # webhook
    { from = "mealie-app"; to = "strata-app"; port = 8080; }
    #    { from = "dr_sre-app"; to = "strata-app"; port = 8080; }
    { from = "hermes-app"; to = "strata-app"; port = 8080; }
    { from = "paperless-paperllama"; to = "strata-app"; port = 8080; }
    # forgejo-runner job containers: ad-hoc CI containers on throw-away per-job networks
    # from podman's ad-hoc pools 10.88.0.0/16 + 10.89.0.0/16 (see modules/forgejo-runner.nix).
    # They are outside the oci-framework range, so nothing is allowed unless listed here:
    # the instance only. falcoFrom = how hosts/zenki/falco.nix recognises them (no static
    # name/address). A literal IPv4 CIDR is emitted for the ip family only (jobs are IPv4 only).
    { from = "10.88.0.0/15"; to = "forgejo-app"; port = 3000; falcoFrom = ''container.name startswith "FORGEJO-ACTIONS-TASK-"''; }
    # ... and nothing else: the generic "to any container accept" below must not apply to them
    { from = "10.88.0.0/15"; to = null; verdict = "drop"; }
]
