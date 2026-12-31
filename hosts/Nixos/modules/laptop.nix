# Laptop power/battery tuning for long runtime (hybrid AMD iGPU + NVIDIA dGPU).
{ lib, pkgs, ... }:
let
	# Same btrfs timeline policy for every subvolume.
	snapperTimeline = {
		FSTYPE = "btrfs";
		TIMELINE_CREATE = true;
		TIMELINE_LIMIT_HOURLY = "3";
		TIMELINE_LIMIT_DAILY = "4";
		TIMELINE_LIMIT_WEEKLY = "2";
		TIMELINE_LIMIT_MONTHLY = "1";
		TIMELINE_MIN_AGE = "1800";
	};
in
{
	services.fwupd.enable = true;

	# Battery-first power management: PPD for desktop integration + auto-switching.
	services.power-profiles-daemon.enable = true;
	services.tuned.enable = false;
	services.tlp.enable = false;

	# Deep sleep when available, lower wakeups. Hibernate resumes from the swapfile.
    boot.kernelParams = [
        "amdgpu.dcdebugmask=0x10"
        "resume=UUID=c955c891-ef0d-4914-bc0e-e84e594bf370"
        "resume_offset=269568"
    ];

     

	services.logind.settings.Login = {
		HandleLidSwitch = "suspend-then-hibernate";
		HandleLidSwitchExternalPower = "suspend";
		HandleLidSwitchDocked = "ignore";
	};
	systemd.sleep.settings.Sleep = {
		MemorySleepMode = "deep";
		HibernateDelaySec = "45min";
	};

	# USB autosuspend / powertop-based tuning.
	powerManagement = {
		enable = true;
		powertop.enable = false;
	};

	networking.networkmanager.wifi.powersave = true;

	# Auto-switch profile by power source + runtime PM for PCI (lets NVIDIA dGPU go D3cold when idle).
	services.udev.extraRules = lib.mkAfter ''
		SUBSYSTEM=="power_supply", ATTR{type}=="Mains", ATTR{online}=="0", RUN+="${pkgs.power-profiles-daemon}/bin/powerprofilesctl set power-saver"
		SUBSYSTEM=="power_supply", ATTR{type}=="Mains", ATTR{online}=="1", RUN+="${pkgs.power-profiles-daemon}/bin/powerprofilesctl set balanced"
		ACTION=="add", SUBSYSTEM=="pci", ATTR{power/control}="auto"
		ACTION=="add", SUBSYSTEM=="power_supply", ATTR{type}=="Battery", ATTR{charge_types}="Long_Life"
		# The built-in keyboard (ITE 8258) must not autosuspend: a suspend/resume cycle
		# recreates it in Hyprland, which used to leave the lock screen without input.
            ACTION=="add", SUBSYSTEM=="usb", ATTR{idVendor}=="048d", ATTR{idProduct}=="c615", ATTR{power/control}="on"
	'';

	# Keep NVIDIA off when unused (PRIME offload already configured in gpu.nix).
	hardware.nvidia.powerManagement.finegrained = true;

	services.fstrim.enable = true;

	# Prefer RAM over swap pressure; zram as compressed backing.
	zramSwap = {
		enable = true;
		algorithm = "zstd";
		memoryPercent = 100;
		priority = 100;
	};

	boot.kernel.sysctl = {
		"vm.swappiness" = 100;
		"vm.page-cluster" = 0;
		"vm.watermark_boost_factor" = 0;
		"vm.watermark_scale_factor" = 125;
	};

	services.earlyoom = {
		enable = true;
		freeMemThreshold = 5;
		freeSwapThreshold = 5;
	};

	# gamemode and mangohud come from gaming.nix; the powertop and
	# power-profiles-daemon services bring their own packages, only the CLI stays here.
	environment.systemPackages = [ pkgs.powertop ];

	services.snapper.configs = {
		root = snapperTimeline // { SUBVOLUME = "/"; };
		home = snapperTimeline // { SUBVOLUME = "/home"; };
	};
}
