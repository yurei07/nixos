# boot.nix by poligle

{ config, lib, pkgs, ... }:
{
    boot.loader.systemd-boot.enable = lib.mkDefault true;
    boot.loader.systemd-boot.editor = lib.mkDefault false;
    boot.loader.efi.canTouchEfiVariables = lib.mkDefault true;
    boot.loader.systemd-boot.configurationLimit = lib.mkDefault 10;
    boot.supportedFilesystems = [ "exfat" "ext4" "vfat" ];
    boot.tmp.cleanOnBoot = lib.mkDefault true;
}
