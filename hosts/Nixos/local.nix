# Everything system-level that is this machine's own, beyond NIHIL.
{ config, lib, pkgs, ... }:
{
	imports = [
		../common/modules/base.nix
		../common/modules/arduino.nix
		../common/modules/fonts.nix
		../common/modules/obs.nix
		./modules/gpu.nix
		./modules/laptop.nix
		./modules/gaming.nix
	];

	stylix.fonts.monospace = {
		package = pkgs.nerd-fonts.victor-mono;
		name = "VictorMono Nerd Font";
	};

	# XWayland runs at scale 1 (force_zero_scaling): Steam scales its own UI instead,
	# which keeps text crisp on the 2560x1600 panel.
	environment.sessionVariables.STEAM_FORCE_DESKTOPUI_SCALING = "1.6";

	nihil.extraWallpapers = [ ../common/materials/wallpapers ];
	nihil.extraCleanWallpapers = [ ../../nihil/wallpapers ./wallpapers-clean ];

	fileSystems = lib.genAttrs [ "/" "/home" "/nix" "/var/log" ] (_: { options = [ "compress=zstd" "noatime" ]; });
	services.btrfs.autoScrub = { enable = true; fileSystems = [ "/" ]; };
	swapDevices = [ { device = "/swap/swapfile"; } ];
}
