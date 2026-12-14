# The live machine: boots on any PC/laptop/VM and logs straight into NIHIL.
{ config, lib, pkgs, modulesPath, inputs, ... }:
{
	imports = [
		(modulesPath + "/installer/cd-dvd/installation-cd-graphical-base.nix")
	];

	# Universal graphics: modesetting and Mesa, no vendor pinning and no fixed monitors.
	services.xserver.enable = lib.mkForce false;
	services.xserver.videoDrivers = [ "modesetting" ];
	hardware.graphics = {
		enable = true;
		enable32Bit = true;
	};

	# The CD profile pulls ZFS into the initrd; its module is broken on the latest
	# kernel, and the installer only makes ext4/btrfs. Same choice as nihil's own image.
	boot.supportedFilesystems.zfs = lib.mkForce false;

	# Straight into the desktop: greetd logs the live user in once at boot,
	# the same session the greeter starts; after logout the greeter is there.
	services.greetd.settings.initial_session = {
		command = "${config.programs.uwsm.package}/bin/uwsm start -e -D Hyprland hyprland.desktop";
		user = config.nihil.user.name;
	};

	users.users.${config.nihil.user.name}.initialHashedPassword = "";
	services.getty.autologinUser = lib.mkForce config.nihil.user.name;

	# Empty passwords and ssh don't mix; the nihil installer image makes the same choice.
	services.openssh.enable = lib.mkForce false;

	services.getty.helpLine = lib.mkForce ''

		Prizrak live. The desktop starts on its own; prizrak-install installs to disk,
		prizrak-help shows the keys, nmtui connects to a network. User: live, no password.
	'';

	# The dummy /etc/nixos/configuration.nix the CD profile clones can't rebuild a flake image.
	installer.cloneConfig = false;

	# Zen is already the browser here; gparted and the editors stay for disk work.
	environment.defaultPackages = lib.mkForce (with pkgs; [
		gparted
		vim
		nano
		mesa-demos
		rsync
	]);

	environment.systemPackages = with pkgs; [
		parted
		gptfdisk
		dosfstools
		e2fsprogs
		btrfs-progs
		cryptsetup
		ntfs3g
		lvm2
		mdadm
		gum
		fzf
		jq
		pciutils
		usbutils
		iw
		networkmanager
		git
	];

	isoImage.edition = "prizrak-live";

	# This flake rides along, and its locked inputs with it: the session copies it to
	# ~/nixos-config (home.nix), and the installer can eval and install even offline.
	environment.etc = {
		"prizrak-config".source = ../.;
		"prizrak-inputs".source = pkgs.symlinkJoin {
			name = "prizrak-inputs";
			paths = with inputs; [
				nixpkgs.outPath
				home-manager.outPath
				stylix.outPath
				zen-browser.outPath
				nix-index-database.outPath
				pi.outPath
				freesm-launcher.outPath
			];
		};
	};

	# The nihil commands work on the writable copy, not on a read-only /etc/nixos.
	nihil.flake = "/home/${config.nihil.user.name}/nixos-config";
	nihil.machineDir = lib.mkForce "iso";
}