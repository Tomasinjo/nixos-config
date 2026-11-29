{ vars, ... }:

{
  services.punktfunk.host = {
    enable = true;
    users = [ vars.username ]; # input + punktfunk groups, needed for virtual gamepads

    # greetd auto-logs into Hyprland which starts graphical-session.target;
    # the host restarts with the session so capture survives compositor restarts
    desktopSession = true;

    settings = { RUST_LOG = "info"; }; # written to host.env

    # openFirewall is a no-op on zenki: networking.firewall is disabled in favor
    # of the hand-written nftables ruleset, ports are opened in hosts/zenki/networking.nix
  };
}
