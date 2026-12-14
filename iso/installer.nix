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

	wayland.windowManager.hyprland.settings.window_rule = [
		{
			name = "prizrak-install";
			match.class = "prizrak-install";
			float = true;
			size = "1100 800";
			center = true;
		}
	];

	xdg.desktopEntries.prizrak-install =
	{
		name = "Install Prizrak NixOS";
		comment = "Install this desktop to disk";
		exec = "kitty --class prizrak-install -e prizrak-install";
		icon = "system-software-install";
		terminal = false;
		categories = [ "System" ];
	};
}