# The live user's home: NIHIL's own, plus this repo's editor and fetch.
{ config, lib, pkgs, theme, ... }:
{
	imports = [
		../hosts/common/user-modules/neovim/neovim.nix
		../hosts/common/user-modules/fastfetch/fastfetch.nix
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
}