{ config, pkgs, inputs, vars, ... }:

{
  programs.dsh = {
    enable = true;
    package = inputs.deepseek-harness.packages.${pkgs.system}.dsh;
    profiles.tui.bundles = [ inputs.deepseek-harness.legacyPackages.${pkgs.system}.bundles.tui ];
    defaultProfile = config.programs.dsh.profiles.tui.materializedName;
  };

  nix.settings = {
    # dsh binary cache
    extra-substituters = [ "https://deepseek-harness-nix.cachix.org" ];
    extra-trusted-public-keys = [
      "deepseek-harness-nix.cachix.org-1:5NrkwLN9veNMhiINtU5ZeV4isXFhFsOwn6Ms7J1M+TA="
    ];
  };
}