# The installer command for the live user: gum TUI, disk tools, and the system's
# own nixos-install. NIHIL_XKB lists the keyboard layouts to validate typed ones.
{ config, lib, pkgs, ... }:
let
	installer = pkgs.writeShellApplication
	{
		name = "prizrak-install";
		runtimeInputs = with pkgs; [
			gum jq curl coreutils gnugrep gawk findutils gnused
			parted gptfdisk dosfstools e2fsprogs btrfs-progs
			util-linux pciutils usbutils kbd
			networkmanager mkpasswd
		];
		runtimeEnv.NIHIL_XKB = "${pkgs.xkeyboard_config}";
		text = builtins.readFile ./prizrak-install.sh;
	};
in
{
	home.packages = [ installer ];
}