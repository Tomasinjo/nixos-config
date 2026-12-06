{ config, pkgs, inputs, vars, ... }:

{
  users.users.${vars.username}.extraGroups = [ 
      "audio"
    ];

  security.rtkit.enable = true; # PulseAudio and PipeWire use this to acquire realtime priority.
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    # jack.enable was removed in 26.11: it injected a global LD_LIBRARY_PATH
    # (impure). If an app needs the JACK API, run it via the `pw-jack` wrapper.
  };
}
