{ vars, ... }:

{
  services.punktfunk.host = {
    enable = true;
    users = [ vars.username ]; # input, punktfunk groups for virtual gamepads
    desktopSession = true;
    autoStart = true;

    settings = { RUST_LOG = "info"; };
  };
}
