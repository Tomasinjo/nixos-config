{ config, pkgs, vars, ... }:

let
  # strata is reached over its podman network DNS name (static ip 10.0.49.2)
  strataUrl = "http://strata-app.zenki.internal:8080";
  # sops secret, root-only: gamemode scripts run as the user, the actual call happens in the
  # root systemd unit below, which reads the key at runtime (never bake it into the store)
  strataKey = config.sops.secrets."apps/strata/app/api_key".path;

  gameStart = pkgs.writeShellScriptBin "game-start" ''
    # fire-and-forget: the unload runs in strata-unload.service so gamemode is not blocked
    /run/current-system/sw/bin/systemctl --no-block start strata-unload.service
  '';
in
{
  environment.systemPackages = [ gameStart ];

  # Unload the strata model when a game starts, freeing GPU memory for the game.
  # Deliberately no counterpart on game end: strata loads the model again on the next request.
  # POST /unload needs the api key and a json content type; no ?wait so it acts immediately
  # (an in-flight request makes strata answer 409 "busy" and keep the model loaded - the
  # unit then fails, which shows up in the journal).
  systemd.services.strata-unload = {
    description = "Unload strata model to free GPU memory";
    after = [ "podman-strata-app.service" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = pkgs.writeShellScript "strata-unload" ''
        exec ${pkgs.curl}/bin/curl -sS --fail-with-body --max-time 280 \
          -X POST -d '{}' \
          -H "Authorization: Bearer $(<${strataKey})" \
          -H "Content-Type: application/json" \
          "${strataUrl}/unload"
      '';
      TimeoutStartSec = 300;
    };
  };

  programs.gamemode.enable = true;
  programs.gamemode.settings = {
    general = {
      ioprio = "off";
      inhibit_screensaver = 0;
      disable_splitlock = 0;
    };
    cpu = {
      pin_cores = "no";
      park_cores = "no";
    };
    custom = {
      start = "${gameStart}/bin/game-start";
    };
  };

  # Polkit rule to allow gamemode's cpugovctl and procsysctl to run without password
  # Also allow starting strata-unload.service for the game mode start script
  security.polkit.extraConfig = ''
    polkit.addRule(function(action, subject) {
      if ((action.id == "com.feralinteractive.GameMode.governor-helper" ||
           action.id == "com.feralinteractive.GameMode.procsys-helper") &&
          subject.user == "${vars.username}") {
        return polkit.Result.YES;
      }
    });

    polkit.addRule(function(action, subject) {
      if (action.id == "org.freedesktop.systemd1.manage-units" &&
          subject.user == "${vars.username}") {
        var verb = action.lookup("verb");
        var unit = action.lookup("unit");
        if (unit == "strata-unload.service" && verb == "start") {
          return polkit.Result.YES;
        }
      }
    });
  '';

  security.sudo.extraRules = [
    {
      users = [ vars.username ];
      commands = [
       { command = "/run/current-system/sw/bin/tee /sys/devices/system/cpu/cpu*/cpufreq/energy_performance_preference"; options = [ "NOPASSWD" ]; }  # this allows changing the file without password for user
      ];
    }
  ];
}
