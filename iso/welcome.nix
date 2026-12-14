# Welcome and keybinds for the live session: once at first start, and any time
# through prizrak-help, SUPER + F1 or the launcher. The keys are settings.json's own.
{ config, lib, pkgs, ... }:
let
	welcome = pkgs.writeShellApplication
	{
		name = "prizrak-welcome";
		runtimeInputs = with pkgs; [ gum jq coreutils ];
		text = ''
			settings="''${PRIZRAK_CONFIG:-$HOME/nixos-config}/iso/settings.json"
			[ -r "$settings" ] || settings=/etc/prizrak-config/iso/settings.json
			state="''${XDG_STATE_HOME:-$HOME/.local/state}/prizrak-live"
			mkdir -p "$state"

			clear
			gum style --bold --foreground 15 --margin "1 2" "P R I Z R A K   L I V E"
			gum style --foreground 7 --margin "0 2" \
				"NixOS 26.05 · Hyprland · NIHIL · Stylix — the real desktop, running from memory." \
				"Nothing here touches your disk until you install."
			echo
			gum style --foreground 15 --bold --margin "0 2" "Install to disk"
			gum style --foreground 7 --margin "0 2" \
				"prizrak-install — one command, an interactive installer: profile, user, GPU, disk." \
				"It is in the launcher too. Wi-Fi first: nmtui, or the applet in the bar."
			echo
			gum style --foreground 15 --bold --margin "0 2" "This flake is yours"
			gum style --foreground 7 --margin "0 2" \
				"$HOME/nixos-config — a writable copy of the whole configuration, inputs included." \
				"Edit it, eval it, install from it; the nihil commands work on it."
			echo
			gum style --foreground 15 --bold --margin "0 2" "Keys"
			{
				jq -r '.programs[] | select(.keys != null) | "\(.name),\(.keys)"' "$settings"
				jq -r '.binds | to_entries[] | select(.value != null)
					| [(.key | gsub("(?<a>[a-z])(?<b>[A-Z])"; "\(.a) \(.b)")
						| (.[0:1] | ascii_upcase) + .[1:]), .value] | join(",")' "$settings"
			} | gum table --separator "," --columns "ACTION,KEYS" --height 24 --widths 24,28
			gum style --foreground 7 --margin "0 2" \
				"Touchpad: three fingers sideways workspaces, down close, up launcher, pinch maximize; four special." \
				"SUPER + F1 or prizrak-help brings this back. Live is ephemeral: it all resets at reboot."
			echo
			read -r -p "Press Enter to close…" || true
			touch "$state/welcomed"
		'';
	};

	help = pkgs.writeShellApplication
	{
		name = "prizrak-help";
		runtimeInputs = [ welcome ];
		text = ''exec prizrak-welcome "$@"'';
	};
in
{
	home.packages = [ welcome help ];

	# NIHIL's own welcome configures a real machine; the live one has this instead.
	# `nihil welcome` still opens it by hand.
	home.file.".local/state/nihil/welcomed".text = "";

	wayland.windowManager.hyprland.settings.window_rule = [
		{
			name = "prizrak-welcome";
			match.class = "prizrak-welcome";
			float = true;
			size = "1000 720";
			center = true;
		}
	];

	systemd.user.services.prizrak-welcome =
	{
		Unit =
		{
			Description = "Welcome and keybinds, once per live boot";
			After = [ "graphical-session.target" "prizrak-live-config.service" ];
			PartOf = [ "graphical-session.target" ];
			ConditionPathExists = "!%h/.local/state/prizrak-live/welcomed";
		};
		Service =
		{
			Type = "oneshot";
			ExecStart = "${pkgs.kitty}/bin/kitty --class prizrak-welcome -e ${welcome}/bin/prizrak-welcome";
		};
		Install.WantedBy = [ "graphical-session.target" ];
	};

	xdg.desktopEntries.prizrak-help =
	{
		name = "Prizrak Live Help";
		comment = "Keybinds and how to install";
		exec = "kitty --class prizrak-welcome -e prizrak-help";
		icon = "help-browser";
		terminal = false;
		categories = [ "System" ];
	};
}