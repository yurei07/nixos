# Laptop-specific power, firmware and maintenance settings.
{
  lib,
  pkgs,
  ...
}:
{
  services.fwupd.enable = true;

  services.power-profiles-daemon.enable = true;
  services.logind = {
    settings.Login = {
      HandleLidSwitch = "suspend";
      HandleLidSwitchDocked = "ignore";
    };
  };

  networking.networkmanager.wifi.powersave = true;

  services.fstrim.enable = true;

  zramSwap = {
    enable = true;
    algorithm = "zstd";
    memoryPercent = 100;
  };

  boot.kernel.sysctl = {
    "vm.swappiness" = 180;
    "vm.page-cluster" = 0;
    "vm.watermark_boost_factor" = 15;
    "vm.watermark_scale_factor" = 125;
  };

  services.earlyoom = {
    enable = true;
    freeMemThreshold = 5;
    freeSwapThreshold = 5;
  };

  programs.gamemode.enable = true;
  environment.systemPackages = [ pkgs.mangohud ];
}
