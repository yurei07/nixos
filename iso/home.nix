# The live user's home: NIHIL's own, plus this repo's editor and fetch.
{ config, lib, pkgs, theme, ... }:
let
	live-config = pkgs.writeShellScript "prizrak-live-config" ''
		set -euo pipefail
		if [ ! -e "$HOME/nixos-config/flake.nix" ]; then
			${pkgs.coreutils}/bin/cp -r /etc/prizrak-config "$HOME/nixos-config"
			${pkgs.coreutils}/bin/chmod -R u+w "$HOME/nixos-config"
		fi
	'';
in
{
	imports = [
		../hosts/common/user-modules/neovim/neovim.nix
		../hosts/common/user-modules/fastfetch/fastfetch.nix
		./welcome.nix
		./installer.nix
	];

	home.packages = with pkgs; [
		mpv
		imv
		feh
		yazi

		nano
		zip
		unrar
		gdu
		dysk
		tree

		cava
		cmatrix
		cbonsai
		mufetch
		peaclock
		pipes
	];

	xdg.userDirs = {
		enable = true;
		setSessionVariables = true;
	};

	home.file.".config/mpv".source = ../hosts/common/materials/mpv;

	# The embedded flake becomes the user's own writable copy as the session starts.
	systemd.user.services.prizrak-live-config = {
		Unit.Description = "Put this flake's writable copy in ~/nixos-config";
		Service = {
			Type = "oneshot";
			RemainAfterExit = true;
			ExecStart = "${live-config}";
		};
		Install.WantedBy = [ "graphical-session.target" ];
	};
}