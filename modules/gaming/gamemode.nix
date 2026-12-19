{ config, pkgs, vars, ... }:

let
  gameStart = pkgs.writeShellScriptBin "game-start" ''
    /run/current-system/sw/bin/systemctl stop podman-strata-app.service
  '';

  gameEnd = pkgs.writeShellScriptBin "game-end" ''
    /run/current-system/sw/bin/systemctl start podman-strata-app.service
  '';
in
{
  environment.systemPackages = [ gameStart gameEnd ];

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
      end = "${gameEnd}/bin/game-end";
    };
  };

  # restart gamemoded daemon at every switch bc sometimes it hangs
  systemd.user.services.gamemoded = {
    restartTriggers = [ config.system.path ];
  };

  # Polkit rule to allow gamemode's cpugovctl and procsysctl to run without password
  # Also allow starting/stopping the strata quadlet unit for the game mode scripts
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
        if (unit == "podman-strata-app.service" && (verb == "start" || verb == "stop" || verb == "restart")) {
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
