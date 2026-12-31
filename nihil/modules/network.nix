# network.nix by poligle

{ config, lib, pkgs, ... }:
{
    networking.networkmanager.enable = true;
    hardware.bluetooth.enable = true;
    # Bluetooth is off while rfkill blocks it, which is how the shell turns it off. The shell keeps
    # that choice and blocks again when an adapter shows up, since systemd-rfkill can lose it.
    hardware.bluetooth.powerOnBoot = lib.mkDefault true;
    # Over LE, the deck's advertisement included, the computer goes by a private address that
    # changes every 15 minutes, not by the adapter's own.
    hardware.bluetooth.settings.General.Privacy = lib.mkDefault "device";
    services.blueman.enable = true;
    networking.networkmanager.wifi.powersave = lib.mkDefault false;
}
