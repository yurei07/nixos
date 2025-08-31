{ inputs, config, lib, pkgs, ... }:
{
  imports = [
    inputs.textfox.homeManagerModules.default
  ];

  textfox = {
    enable = true;
    profile = "/home/Prizrak/.zen/w9wtn217.Default Profile";
    config = {
        # Optional config
    };
};

  # This block installs Zen-Browser.
  programs.firefox = {
    enable = true;
  };
}
