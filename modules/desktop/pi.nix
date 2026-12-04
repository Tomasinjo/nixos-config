{ pkgs, vars, ... }:

{
  services.pi-coding-agent = {
    enable = true;

    users = [ "tom" ];

    agentFiles = {
      settings = {
        value = {
          theme = "dark";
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
}
