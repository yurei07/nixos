# Everything system-level that is this machine's own, beyond NIHIL.
{ config, lib, pkgs, ... }:
{
	imports = [
		../common/modules/base.nix
		../common/modules/arduino.nix
		../common/modules/fonts.nix
		../common/modules/obs.nix
		./modules/gpu.nix
	];

	nihil.extraWallpapers = [ ../common/materials/wallpapers ];
	nihil.extraCleanWallpapers = [ ../../nihil/wallpapers ./wallpapers-clean ];

	services.fwupd.enable = true;
	services.fstrim.enable = true;
}
