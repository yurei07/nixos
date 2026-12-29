# This machine's Home Manager config, on top of NIHIL's own home.
{ config, lib, pkgs, theme, machineInputs, inputs, ... }:
{
	imports = [
		../common/user-modules/neovim/neovim.nix
		../common/user-modules/fastfetch/fastfetch.nix
	];

	home.packages = with pkgs; [
		calibre
		foliate
		libreoffice-qt
		obsidian
		telegram-desktop
		vesktop
		rnote

		arduino-ide
		arduino-cli

		mpv
		mpvpaper
		imv
		feh
		imagemagick

		bottles
		protontricks
		gpu-screen-recorder
		scrcpy
		machineInputs.freesm-launcher.packages.${pkgs.stdenv.hostPlatform.system}.default
		inputs.life-tracker.packages.${pkgs.stdenv.hostPlatform.system}.default

		nano
		zip
		unrar
		opencode
		gh
		gdu
		dysk
		lazydocker
		nvtopPackages.full
		networkmanager_dmenu
		pavucontrol
		pulseaudio
		android-tools
		usbutils
		stress-ng
		killall
		libnotify
		hicolor-icon-theme
		easyeffects
		rnnoise-plugin
		lsp-plugins

		php84Packages.composer

		peaclock
		mufetch
		cbonsai
		pipes
		cava
		tree
		cmatrix
		yazi
		matugen
		drawio
		zola
		pomodoro-gtk
		blanket
	];

	xdg.userDirs = {
		enable = true;
		setSessionVariables = true;
	};

	home.file.".config/mpv".source = ../common/materials/mpv;
}
