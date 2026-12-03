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
    };

    #extensions = [ "git:github.com/user/repo" ];

    extraEnv = {
      PI_THEME = "catppuccin-mocha";
      PI_LOG_LEVEL = "info";
    };
  };
}