{ config, pkgs, vars, ... }:

let
  piPackage = config.services.pi-coding-agent.package;
  piExamples = "${piPackage}/lib/pi/examples/extensions";
in
{
  services.pi-coding-agent = {
    enable = true;

    users = [ "tom" ];

    agentFiles = {
      settings = {
        value = {
          theme = "dark";
          packages = [
            "npm:@99percentpeople/pi-ssh-remote@0.6.3"
          ];
          extensions = [
            "${piExamples}/todo.ts"
            "${piExamples}/notify.ts"
            "${piExamples}/subagent"
          ];
          prompts = [
            "${piExamples}/subagent/prompts"
          ];
        };
      };
      #keybindings = {
      #  value = {
      #    "tui.editor.historyPrevious" = "ctrl+p";
      #  };
      #};
      mcp = {
        value = {
          mcpServers = {
            nixos = {
              command = "${pkgs.mcp-nixos}/bin/mcp-nixos";
              description = "Search NixOS/nixpkgs packages and options, Home Manager, Nixvim and nix-darwin options, NixOS wiki, nix.dev, flake registries, and this machine's flake inputs";
              exposure = "direct";
              timeout = 120;
            };

            fetch = {
              command = "${pkgs.mcp-server-fetch}/bin/mcp-server-fetch";
              description = "Fetch a URL and return its content as markdown, for docs, blog posts, GitHub pages and raw files";
              exposure = "direct";
              timeout = 60;
            };

            searxng = {
              command = "${pkgs.mcp-searxng}/bin/mcp-searxng";
              env = {
                SEARXNG_URL = "https://search.${vars.net.domain}";
              };
              description = "Private web search via SearXNG: search the web, refine queries with suggestions, and inspect instance capabilities";
              exposure = "direct";
              timeout = 60;
            };

            grafana = {
              command = "${pkgs.mcp-grafana}/bin/mcp-grafana";
              env = {
                GRAFANA_URL = "https://graf.${vars.net.domain}";
                GRAFANA_SERVICE_ACCOUNT_TOKEN = "!sops -d --extract '[\"apps\"][\"grafana\"][\"mcp_token\"]' ${vars.dir.nixos_config}/secrets/apps.yaml | tr -d '\\n'";
              };
              description = "Query and manage Grafana dashboards, datasources, Prometheus/Loki data, alerting, incidents, annotations, and snapshots";
              exposure = "codemode";
              timeout = 120;
            };

            playwright = {
              command = "${pkgs.playwright-mcp}/bin/playwright-mcp";
              args = [
                "--headless"
                "--isolated"
                "--output-dir"
                "~/.cache/pi-playwright"
              ];
              description = "Drive a real headless browser: navigate JS-rendered sites, snapshot pages, click and fill forms";
              exposure = "codemode";
              toolExposure = {
                browser_navigate = "direct";
                browser_snapshot = "direct";
                browser_click = "direct";
                browser_find = "direct";
              };
              timeout = 120;
            };
          };
        };
      };
    };

    extraEnv = {
      PI_THEME = "catppuccin-mocha";
      PI_LOG_LEVEL = "info";
    };
  };

  system.activationScripts.piCodingAgentAgents = let
    user = vars.username;
    userConfig = config.users.users.${user};
  in {
    deps = [ "piCodingAgentConfig" ];
    text = ''
      install -d -o ${user} -g ${userConfig.group} ${userConfig.home}/.pi/agent/agents
      for f in ${piExamples}/subagent/agents/*.md; do
        ln -sf "$f" "${userConfig.home}/.pi/agent/agents/$(basename "$f")"
        chown -h ${user}:${userConfig.group} "${userConfig.home}/.pi/agent/agents/$(basename "$f")"
      done
    '';
  };
}
