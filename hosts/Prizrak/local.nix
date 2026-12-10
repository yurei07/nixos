# Everything system-level that is this machine's own, beyond NIHIL.
{ config, lib, pkgs, ... }:
{
	imports = [
		../common/modules/arduino.nix
		../common/modules/fonts.nix
		../common/modules/obs.nix
		./modules/gpu.nix
		./modules/laptop.nix
	];

	services.xserver.xkb.options = "grp:alt_shift_toggle";

	system.stateVersion = "25.05";

	stylix.fonts.monospace = {
		package = pkgs.nerd-fonts.victor-mono;
		name = "VictorMono Nerd Font";
	};

	programs.nix-ld.enable = true;
	programs.steam.enable = true;

	nihil.extraWallpapers = [ ./wallpapers ];
	nihil.extraCleanWallpapers = [ ../../nihil/wallpapers ./wallpapers-clean ];

	virtualisation.docker = {
		enable = true;
		autoPrune.enable = true;
	};
	services.zerotierone.enable = true;
	services.tailscale.enable = true;
	networking.firewall.trustedInterfaces = [ "tailscale0" ];
	services.flatpak.enable = true;
	services.usbmuxd.enable = true;
	services.gnome.gnome-browser-connector.enable = true;
	services.upower.enable = true;

	services.hardware.openrgb = {
		enable = true;
		package = pkgs.openrgb-with-all-plugins;
		motherboard = "amd";
		server.port = 6742;
	};

	users.users.${config.nihil.user.name}.extraGroups = [ "docker" "adbusers" ];

	nixpkgs.overlays = [
		(final: prev: {
			pythonPackagesExtensions = prev.pythonPackagesExtensions ++ [
				(pyFinal: pyPrev: {
					patool = pyPrev.patool.overridePythonAttrs (old: {
						doCheck = false;
					});
				})
			];
		})
	];
}
