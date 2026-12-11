# Shared system baseline for all hosts.
{ config, lib, pkgs, ... }:
{
	services.xserver.xkb.options = "grp:alt_shift_toggle";

	system.stateVersion = "25.05";

	programs.nix-ld.enable = true;
	programs.steam.enable = true;
	programs.nix-index-database.comma.enable = true;

	environment.systemPackages = with pkgs; [
		statix
		nix-du
	];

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
