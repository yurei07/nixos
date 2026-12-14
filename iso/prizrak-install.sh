# prizrak-install: the live ISO's interactive installer. It asks, plans, and only
# then touches a disk; the configuration it writes follows hosts/Prizrak and hosts/PC.

config="${PRIZRAK_CONFIG:-$HOME/nixos-config}"

say() { gum style --foreground 15 "$@"; }
dim() { gum style --foreground 7 "$@"; }
die() { gum style --foreground 1 "$@" >&2; exit 1; }

if [ "$(id -u)" != 0 ]; then
	exec sudo PRIZRAK_CONFIG="$config" "$0" "$@"
fi

valid_user() {
	case $1 in
		root | nobody | nixbld* | systemd-* | messagebus | polkituser | sshd | nscd | dhcpcd | uuidd | tss \
			| greeter | avahi | rtkit | geoclue | colord | fwupd-refresh | nm-openvpn | nm-iodine | live | nixos) return 1 ;;
	esac
	[[ $1 =~ ^[a-z_][a-z0-9_-]{0,31}$ ]]
}
valid_host() { [[ $1 =~ ^[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?$ ]]; }

clear
gum style --bold --foreground 15 --margin "1 2" "P R I Z R A K   I N S T A L L"
dim "Installs this flake's desktop to a disk. Nothing is erased before an explicit confirmation."
echo

[ -d /sys/firmware/efi ] || die "NIHIL boots with systemd-boot, which needs UEFI: this machine started in legacy BIOS mode."

if [ ! -f /iso/nix-store.squashfs ]; then
	gum confirm "This does not look like the live ISO. Continue anyway?" --default=false || exit 0
fi

if [ ! -f "$config/flake.nix" ]; then
	[ -d /etc/prizrak-config ] || die "No flake at $config and no embedded copy to make one from."
	cp -r /etc/prizrak-config "$config"
	chmod -R u+w "$config"
fi
cd "$config" || die "Cannot enter $config."
[ -d hosts ] || die "$config has no hosts/ directory: not this flake."

exec 9> /run/prizrak-install.lock
flock -n 9 || die "Another installation is already running."

while ! curl -fsI --max-time 6 https://cache.nixos.org > /dev/null 2>&1; do
	choice=$(gum choose --header "No network. The flake's inputs are embedded, but downloads may still be needed." \
		"Connect Wi-Fi (nmtui)" "Retry" "Continue offline") || exit 0
	case $choice in
		"Connect Wi-Fi (nmtui)") nmtui-connect || true ;;
		"Continue offline") break ;;
		*) sleep 2 ;;
	esac
done

say "Machine"
profile=$(gum choose --header "Profile" Laptop Desktop) || exit 0
until valid_host "${hostname:-}"; do
	hostname=$(gum input --header "Hostname (the network name)" --value "nixos") || exit 0
done
suggested=$(printf '%s' "$hostname" | sed 's/^\(.\)/\U\1/')
until [[ ${hostdir:-} =~ ^[A-Za-z0-9_-]+$ ]] && [ ! -e "hosts/$hostdir" ]; do
	hostdir=$(gum input --header "Host directory (hosts/<name>, must not exist yet)" --value "$suggested") || exit 0
	[ ! -e "hosts/$hostdir" ] || dim "hosts/$hostdir already exists: pick another name."
done

say "User"
until valid_user "${username:-}"; do
	username=$(gum input --header "Username (lowercase letters, digits, - and _)" --value "prizrak") || exit 0
done
fullname=$(gum input --header "Full name (optional)" --placeholder "Prizrak") || exit 0
fullname=${fullname//[:$'\r\n']/}
while true; do
	password=$(gum input --password --header "Password") || exit 0
	again=$(gum input --password --header "Password, again") || exit 0
	if [ -n "$password" ] && [ "$password" = "$again" ]; then
		break
	fi
	dim "Empty or mismatched: try again."
done
hash=$(mkpasswd -m sha-512 "$password")
password="" again=""

say "Region"
locale=$(gum choose --header "Locale" en_US.UTF-8 ru_RU.UTF-8 de_DE.UTF-8 es_ES.UTF-8 fr_FR.UTF-8 it_IT.UTF-8 pt_BR.UTF-8 Other) || exit 0
if [ "$locale" = Other ]; then
	until [[ $locale =~ ^[a-z]{2}_[A-Z]{2}\.UTF-8$ ]]; do
		locale=$(gum input --header "Locale (ll_CC.UTF-8)" --placeholder "pl_PL.UTF-8") || exit 0
	done
fi
language=$([[ $locale == es_* ]] && printf es || printf en)

zone=$(curl -fs --max-time 6 https://ipapi.co/timezone || true)
if [ -n "$zone" ] && ! timedatectl list-timezones | grep -qxF "$zone"; then
	zone=""
fi
if [ -z "$zone" ] || ! gum confirm "Time zone: $zone. Keep it?" --affirmative Keep --negative "Pick another"; then
	zone=$(timedatectl list-timezones | gum filter --header "Time zone") || exit 0
fi

layout=$(gum choose --header "Keyboard layout" us,ru us de fr es gb it pt latam Other) || exit 0
if [ "$layout" = Other ]; then
	rules=$(find -L "$NIHIL_XKB" -name base.lst -print -quit)
	layout=""
	while [ -z "$layout" ]; do
		typed=$(gum input --header "XKB layout(s), comma-separated" --placeholder "us,ru") || exit 0
		ok=yes
		IFS=',' read -ra parts <<< "$typed"
		for part in "${parts[@]}"; do
			grep -q "^ *$part " "$rules" || ok=no
		done
		[ "$ok" = yes ] && layout=$typed
	done
fi

say "Graphics"
gpu=$(gum choose --header "GPU / drivers" \
	"AMD (AMDGPU + Mesa)" \
	"Intel (modesetting + Mesa)" \
	"NVIDIA (open kernel module)" \
	"NVIDIA (proprietary)" \
	"Hybrid: AMD/Intel iGPU + NVIDIA" \
	"VM / generic (modesetting)") || exit 0
nv_mode=open nv_branch=stable nv_bus="" igpu_bus="" igpu_vendor=""
case $gpu in
	"NVIDIA (open kernel module)" | "NVIDIA (proprietary)" | "Hybrid: AMD/Intel iGPU + NVIDIA")
		if [[ $gpu == *proprietary* ]]; then
			nv_mode=proprietary
		fi
		nv_branch=$(gum choose --header "NVIDIA driver branch (as on the pc host)" \
			"stable (recommended)" "beta (experimental)") || exit 0
		nv_branch=${nv_branch%% *}
		;;
esac
if [ "$gpu" = "Hybrid: AMD/Intel iGPU + NVIDIA" ]; then
	# The bus IDs prime needs, from the hardware itself: vendor IDs, display class only.
	bus_of() {
		lspci -Dnn | grep -E "\[$1:" | grep -E '\[03[0-9a-f]{2}\]' | head -1 |
			awk '{ split($1, a, ":"); split(a[3], b, ".");
				printf "PCI:%d:%d:%d", strtonum("0x" a[2]), strtonum("0x" b[1]), strtonum("0x" b[2]) }'
	}
	nv_bus=$(bus_of 10de)
	igpu_bus=$(bus_of 1002)
	if [ -n "$igpu_bus" ]; then
		igpu_vendor=amd
	else
		igpu_bus=$(bus_of 8086)
		igpu_vendor=intel
	fi
	[ -n "$nv_bus" ] && [ -n "$igpu_bus" ] ||
		die "Hybrid needs both an NVIDIA and an AMD/Intel display controller; lspci found only one. Pick another GPU option."
fi

say "Options"
laptop_tweaks=no gaming=no
if [ "$profile" = laptop ]; then
	if gum confirm "Laptop tweaks (power profiles, lid, zram, earlyoom, firmware)?" --default=true; then
		laptop_tweaks=yes
	fi
else
	if gum confirm "Laptop tweaks on this desktop?" --default=false; then
		laptop_tweaks=yes
	fi
fi
if gum confirm "Gaming extras (gamemode + MangoHud; Steam is already in the base)?" --default=true; then
	gaming=yes
fi
extras_raw=$(gum choose --no-limit --header "Extra packages (space selects, enter confirms)" \
	telegram-desktop vesktop obsidian libreoffice-qt foliate calibre \
	bottles protontricks gpu-screen-recorder scrcpy \
	arduino-ide arduino-cli rnote "composer (PHP)" \
	yazi lazydocker easyeffects) || exit 0
mapfile -t extras <<< "$extras_raw"
[ -n "${extras[0]}" ] || extras=()

say "Disk"
# Never the disk the live system started from, nor one holding an iso9660 (the USB
# still, when the image was copied to RAM).
live=""
source=$(findmnt -no SOURCE /iso 2> /dev/null || true)
if [ -n "$source" ]; then
	live=$(lsblk -lnspo NAME,TYPE "$source" 2> /dev/null | awk '$2 == "disk" { print $1; exit }' || true)
fi
candidates=()
while read -r d; do
	if lsblk -no FSTYPE "$d" 2> /dev/null | grep -qx iso9660; then
		continue
	fi
	if [ "$(blockdev --getsize64 "$d")" -ge 20000000000 ]; then
		candidates+=("$d")
	fi
done < <(lsblk -dbnpo NAME,SIZE,RO,TYPE | awk -v live="$live" \
	'$4 == "disk" && $3 == 0 && $1 != live && $1 !~ /^\/dev\/(fd|zram|ram|loop)[0-9]/ { print $1 }')
[ "${#candidates[@]}" -gt 0 ] || die "No suitable disk: need at least 20 GB, other than the live USB."
options=()
for d in "${candidates[@]}"; do
	options+=("$d   $(lsblk -dno SIZE "$d" | tr -d ' ')   $(lsblk -dno MODEL "$d" | sed 's/ *$//')")
done
choice=$(gum choose --header "Install on which disk?" "${options[@]}") || exit 0
disk=${choice%% *}

fs=$(gum choose --header "Filesystem" "btrfs (subvolumes, zstd)" "ext4") || exit 0
fs=${fs%% *}
swap=$(gum choose --header "Swap (NIHIL already uses zram)" "none" "4 GB swapfile" "8 GB swapfile" "16 GB swapfile") || exit 0
swap_gb=${swap%% *}

plan=/run/prizrak-install.plan
(
	umask 077
	{
		printf 'profile=%q\n' "$profile"
		printf 'hostname=%q\n' "$hostname"
		printf 'hostdir=%q\n' "$hostdir"
		printf 'username=%q\n' "$username"
		printf 'fullname=%q\n' "$fullname"
		printf 'hash=%q\n' "$hash"
		printf 'locale=%q\n' "$locale"
		printf 'language=%q\n' "$language"
		printf 'zone=%q\n' "$zone"
		printf 'layout=%q\n' "$layout"
		printf 'gpu=%q\n' "$gpu"
		printf 'nv_mode=%q\n' "$nv_mode"
		printf 'nv_branch=%q\n' "$nv_branch"
		printf 'nv_bus=%q\n' "$nv_bus"
		printf 'igpu_bus=%q\n' "$igpu_bus"
		printf 'igpu_vendor=%q\n' "$igpu_vendor"
		printf 'laptop_tweaks=%q\n' "$laptop_tweaks"
		printf 'gaming=%q\n' "$gaming"
		printf 'disk=%q\n' "$disk"
		printf 'fs=%q\n' "$fs"
		printf 'swap_gb=%q\n' "$swap_gb"
		declare -p extras
	} > "$plan"
)

echo
gum style --border rounded --padding "1 2" --foreground 15 \
	"Profile:   $profile" \
	"Host:      $hostname (hosts/$hostdir)" \
	"User:      $username${fullname:+ ($fullname)}" \
	"Locale:    $locale" \
	"Time zone: $zone" \
	"Keyboard:  $layout" \
	"GPU:       $gpu${nv_branch:+ ($nv_branch)}" \
	"Laptop:    $laptop_tweaks   Gaming: $gaming" \
	"Extras:    ${extras[*]:-none}" \
	"Disk:      $disk   $fs   swap: $swap_gb"
echo
lsblk -o NAME,SIZE,FSTYPE,LABEL,MOUNTPOINTS "$disk"
echo
gum style --foreground 1 --bold --margin "1 0" "ALL DATA ON $disk WILL BE ERASED."
typed=$(gum input --header "Type the disk path to confirm" --placeholder "$disk") || exit 0
[ "$typed" = "$disk" ] || die "Confirmation does not match: nothing was changed."
gum confirm "Erase $disk and install?" --affirmative "Erase and install" --negative Cancel --default=false || exit 0

# Nothing on the disk may be in use: swap off, mounts gone, LVM/RAID stopped, and
# whatever still holds it stops the installation before anything is erased.
umount -R /mnt 2> /dev/null || true
mapfile -t devices < <(lsblk -lnpo NAME "$disk")
for p in "${devices[@]}"; do
	swapoff "$p" 2> /dev/null || true
	umount "$p" 2> /dev/null || true
done
while read -r vg; do
	if [ -n "$vg" ]; then
		vgchange -an "$vg" > /dev/null 2>&1 || true
	fi
done < <(pvs --noheadings -o vg_name "${devices[@]}" 2> /dev/null | sort -u)
while read -r md; do
	if [ -n "$md" ]; then
		mdadm --stop "$md" > /dev/null 2>&1 || true
	fi
done < <(lsblk -lnpo NAME,TYPE "$disk" 2> /dev/null | awk '$2 ~ /^raid/ { print $1 }' | sort -u)
held=""
for p in "${devices[@]}"; do
	for holder in "/sys/class/block/${p##*/}/holders/"*; do
		if [ -e "$holder" ]; then
			held="$held ${holder##*/}"
		fi
	done
done
[ -z "$held" ] || die "Still in use by:$held. Stop it and run again."

say "Partitioning $disk"
wipefs -af "$disk" > /dev/null
sgdisk --zap-all "$disk" > /dev/null
sgdisk -n1:0:+1G -t1:ef00 -c1:BOOT -n2:0:0 -t2:8300 -c2:nixos "$disk" > /dev/null
partprobe "$disk" || die "The kernel did not pick up the new partitions."
udevadm settle
part() { if [[ $disk =~ [0-9]$ ]]; then printf '%sp%s' "$disk" "$1"; else printf '%s%s' "$disk" "$1"; fi; }
boot=$(part 1)
root=$(part 2)
mkfs.fat -F 32 -n BOOT "$boot" > /dev/null
if [ "$fs" = btrfs ]; then
	mkfs.btrfs -f -L nixos "$root" > /dev/null
	mount "$root" /mnt
	for volume in @ @home @nix @log; do
		btrfs subvolume create "/mnt/$volume" > /dev/null
	done
	umount /mnt
	mount_opts=compress=zstd,noatime
	mount -o "subvol=@,$mount_opts" "$root" /mnt
	mkdir -p /mnt/home /mnt/nix /mnt/var/log /mnt/boot
	mount -o "subvol=@home,$mount_opts" "$root" /mnt/home
	mount -o "subvol=@nix,$mount_opts" "$root" /mnt/nix
	mount -o "subvol=@log,$mount_opts" "$root" /mnt/var/log
else
	mkfs.ext4 -F -L nixos "$root" > /dev/null
	mount "$root" /mnt
	mkdir -p /mnt/boot
fi
mount -o umask=0077 "$boot" /mnt/boot

if [ "$swap_gb" != none ]; then
	if [ "$fs" = btrfs ]; then
		mkdir -p /mnt/swap
		chattr +C /mnt/swap
	fi
	fallocate -l "${swap_gb}G" /mnt/swap/swapfile
	chmod 600 /mnt/swap/swapfile
	mkswap /mnt/swap/swapfile > /dev/null
fi

say "Generating hosts/$hostdir"
nix flake metadata "$config" > /dev/null 2>&1 || die "The flake at $config does not evaluate; fix it first."
nixos-generate-config --root /mnt > /dev/null
dir="hosts/$hostdir"
mkdir -p "$dir/modules" "$dir/wallpapers-clean"
touch "$dir/wallpapers-clean/.gitkeep"
cp /mnt/etc/nixos/hardware-configuration.nix "$dir/hardware-configuration.nix"
ln -s ../Prizrak/themes "$dir/themes"

# The screens this machine actually has, as the nihil installer reads them.
outputs='{}'
for connector in /sys/class/drm/card*-*; do
	[ "$(cat "$connector/status" 2> /dev/null)" = connected ] || continue
	name=${connector##*/}
	name=${name#card*-}
	resolution=$(head -n 1 "$connector/modes" 2> /dev/null || true)
	[[ $resolution =~ ^([0-9]+)x([0-9]+) ]] || continue
	outputs=$(jq --arg name "$name" --argjson width "${BASH_REMATCH[1]}" --argjson height "${BASH_REMATCH[2]}" \
		'. + { ($name): { width: $width, height: $height } }' <<< "$outputs")
done
[ "$outputs" != '{}' ] || outputs='{ "Virtual-1": { "width": 1920, "height": 1080 } }'

model=""
if grep -qi thinkpad /sys/class/dmi/id/product_version 2> /dev/null; then
	model=thinkpad
fi
fingerprint=false
if lsusb 2> /dev/null | grep -qiE 'fingerprint|synaptics.*(fp|finger)|goodix|elan.*fp|validity'; then
	fingerprint=true
fi

# The keys and gestures are the live settings' own; Help is a live-only program.
jq -n \
	--arg name "$username" --arg fullName "$fullname" --arg host "$hostname" \
	--arg language "$language" --arg locale "$locale" --arg zone "$zone" \
	--arg layout "$layout" --arg model "$model" \
	--argjson outputs "$outputs" --argjson fingerprint "$fingerprint" \
	--argjson binds "$(jq '.binds' iso/settings.json)" \
	--argjson gestures "$(jq '.gestures' iso/settings.json)" \
	--argjson programs "$(jq '[.programs[] | select(.name != "Help")]' iso/settings.json)" \
	'{
		version: 1,
		user: { name: $name, fullName: $fullName },
		host: { name: $host },
		language: $language,
		locale: $locale,
		timeZone: $zone,
		keyboard: { layout: $layout, variant: "", model: $model },
		outputs: $outputs,
		wallpaper: "night",
		nilo: { enable: false, acceleration: "cpu", integratedGpu: false },
		binds: $binds,
		gestures: $gestures,
		programs: $programs,
		fingerprint: $fingerprint,
		ssh: false
	}' > "$dir/settings.json"

release=$(nixos-version | cut -d . -f 1,2)
imports="../common/modules/base.nix
		../common/modules/arduino.nix
		../common/modules/fonts.nix
		../common/modules/obs.nix
		./modules/gpu.nix"
if [ "$laptop_tweaks" = yes ]; then
	imports="$imports
		./modules/laptop.nix"
fi
if [ "$gaming" = yes ]; then
	imports="$imports
		./modules/gaming.nix"
fi
fs_block=""
if [ "$fs" = btrfs ]; then
	fs_block='	fileSystems = lib.genAttrs [ "/" "/home" "/nix" "/var/log" ] (_: { options = [ "compress=zstd" "noatime" ]; });
	services.btrfs.autoScrub = { enable = true; fileSystems = [ "/" ]; };'
fi
swap_block=""
if [ "$swap_gb" != none ]; then
	swap_block='	swapDevices = [ { device = "/swap/swapfile"; } ];'
fi
locale_block=""
if [ "$locale" != en_US.UTF-8 ]; then
	locale_block="	i18n.supportedLocales = [ \"en_US.UTF-8/UTF-8\" \"$locale/UTF-8\" ];"
fi
cat > "$dir/local.nix" << EOF
# Generated by prizrak-install: this machine's own system settings.
{ config, lib, pkgs, ... }:
{
	imports = [
		$imports
	];

	system.stateVersion = lib.mkForce "$release";

	users.users.$username.initialHashedPassword = "$hash";

$locale_block

	stylix.fonts.monospace = {
		package = pkgs.nerd-fonts.victor-mono;
		name = "VictorMono Nerd Font";
	};

	nihil.extraWallpapers = [ ../common/materials/wallpapers ];
	nihil.extraCleanWallpapers = [ ../../nihil/wallpapers ./wallpapers-clean ];

$fs_block
$swap_block
}
EOF

case $gpu in
	"AMD (AMDGPU + Mesa)")
		cat > "$dir/modules/gpu.nix" << 'EOF'
# Generated by prizrak-install: AMDGPU + Mesa, as on the nixos host.
{ pkgs, ... }:
{
	services.xserver.videoDrivers = [ "amdgpu" ];
	hardware.amdgpu.initrd.enable = true;

	hardware.graphics = {
		enable = true;
		enable32Bit = true;
		extraPackages = with pkgs; [ libva libva-utils ];
	};

	environment.systemPackages = with pkgs; [ vulkan-tools mesa-demos ];
}
EOF
		;;
	"Intel (modesetting + Mesa)")
		cat > "$dir/modules/gpu.nix" << 'EOF'
# Generated by prizrak-install: Intel iGPU, modesetting + Mesa.
{ pkgs, ... }:
{
	services.xserver.videoDrivers = [ "modesetting" ];
	boot.initrd.kernelModules = [ "i915" ];

	hardware.graphics = {
		enable = true;
		enable32Bit = true;
		extraPackages = with pkgs; [ intel-media-driver libva libva-utils ];
	};

	environment.systemPackages = with pkgs; [ vulkan-tools mesa-demos ];
}
EOF
		;;
	"NVIDIA (open kernel module)" | "NVIDIA (proprietary)" | "Hybrid: AMD/Intel iGPU + NVIDIA")
		open=true
		if [ "$nv_mode" = proprietary ]; then
			open=false
		fi
		prime_block=""
		if [ "$gpu" = "Hybrid: AMD/Intel iGPU + NVIDIA" ]; then
			igpu_attr=intelBusID
			if [ "$igpu_vendor" = amd ]; then
				igpu_attr=amdgpuBusID
			fi
			prime_block="		prime = {
			offload.enable = true;
			offload.enableOffloadCmd = true;
			$igpu_attr = \"$igpu_bus\";
			nvidiaBusID = \"$nv_bus\";
		};"
		fi
		cat > "$dir/modules/gpu.nix" << EOF
# Generated by prizrak-install: NVIDIA, as on the pc host.
# The kernel stays on 6.18: the driver does not build against the latest yet.
{ config, pkgs, ... }:
{
	boot.kernelPackages = pkgs.linuxKernel.packages.linux_6_18;

	services.xserver.videoDrivers = [ "nvidia" ];

	hardware.nvidia = {
		modesetting.enable = true;
		open = $open;
		nvidiaSettings = true;
		package = config.boot.kernelPackages.nvidiaPackages.$nv_branch;
		powerManagement.enable = true;
		nvidiaPersistenced = true;
$prime_block
	};

	hardware.graphics = {
		enable = true;
		enable32Bit = true;
	};
}
EOF
		;;
	*)
		cat > "$dir/modules/gpu.nix" << 'EOF'
# Generated by prizrak-install: VM / generic, modesetting + Mesa.
{ pkgs, ... }:
{
	services.xserver.videoDrivers = [ "modesetting" ];
	hardware.graphics = {
		enable = true;
		enable32Bit = true;
	};
}
EOF
		;;
esac

if [ "$laptop_tweaks" = yes ]; then
	cat > "$dir/modules/laptop.nix" << 'EOF'
# Generated by prizrak-install: laptop power, firmware and maintenance,
# as on the nixos host.
{ lib, pkgs, ... }:
{
	services.fwupd.enable = true;

	services.power-profiles-daemon.enable = true;
	services.logind.settings.Login = {
		HandleLidSwitch = "suspend";
		HandleLidSwitchDocked = "ignore";
	};

	networking.networkmanager.wifi.powersave = true;

	services.fstrim.enable = true;

	zramSwap = {
		enable = true;
		algorithm = "zstd";
		memoryPercent = 100;
	};

	boot.kernel.sysctl = {
		"vm.swappiness" = 180;
		"vm.page-cluster" = 0;
		"vm.watermark_boost_factor" = 15;
		"vm.watermark_scale_factor" = 125;
	};

	services.earlyoom = {
		enable = true;
		freeMemThreshold = 5;
		freeSwapThreshold = 5;
	};
}
EOF
fi

if [ "$gaming" = yes ]; then
	cat > "$dir/modules/gaming.nix" << 'EOF'
# Generated by prizrak-install: CPU boost while gaming and the performance overlay.
{ pkgs, ... }:
{
	programs.gamemode.enable = true;
	environment.systemPackages = [ pkgs.mangohud ];
}
EOF
fi

extras_nix=""
for pkg in "${extras[@]}"; do
	case $pkg in
		"composer (PHP)") extras_nix+="		php84Packages.composer"$'\n' ;;
		*) extras_nix+="		$pkg"$'\n' ;;
	esac
done
cat > "$dir/home.nix" << EOF
# Generated by prizrak-install: this machine's Home Manager config.
{ config, lib, pkgs, theme, machineInputs, ... }:
{
	imports = [
		../common/user-modules/neovim/neovim.nix
		../common/user-modules/fastfetch/fastfetch.nix
	];

	home.packages = with pkgs; [
		mpv
		mpvpaper
		imv
		feh
		imagemagick

		nano
		zip
		unrar
		gdu
		dysk
		tree
		yazi
$extras_nix
	];

	xdg.userDirs = {
		enable = true;
		setSessionVariables = true;
	};

	home.file.".config/mpv".source = ../common/materials/mpv;
}
EOF

say "Checking the configuration (nix eval)"
if ! nix eval ".#nixosConfigurations.${hostname}.config.system.build.toplevel.drvPath" > /dev/null 2> /tmp/prizrak-eval.log; then
	tail -n 30 /tmp/prizrak-eval.log >&2
	die "Eval failed. hosts/$hostdir is written and the disk is mounted at /mnt: fix the config, then run nixos-install --flake $config#$hostname"
fi

# The installed system keeps its own copy of the flake, where nihil rebuild looks.
say "Copying the flake to the new system"
rm -rf /mnt/etc/nixos
mkdir -p /mnt/etc/nixos
cp -r "$config/." /mnt/etc/nixos/
chmod -R u+w /mnt/etc/nixos

log=/tmp/prizrak-install.log
say "Installing (log: $log)"
if ! nixos-install --flake "/mnt/etc/nixos#$hostname" --no-root-passwd --no-channel-copy 2>&1 | tee "$log"; then
	die "nixos-install failed; see $log. The configuration is in /mnt/etc/nixos."
fi

# The Wi-Fi joined to install is there at the first boot too.
for conn in /etc/NetworkManager/system-connections/*.nmconnection; do
	if [ -f "$conn" ] && grep -qx 'type=wifi' "$conn"; then
		install -d -m 700 /mnt/etc/NetworkManager/system-connections
		install -m 600 "$conn" "/mnt/etc/NetworkManager/system-connections/${conn##*/}"
	fi
done

echo
gum style --foreground 15 --bold --margin "1 0" \
	"Installed. The new system's flake is /etc/nixos, host: $hostname, user: $username."
if gum confirm "Reboot into the new system?" --affirmative Reboot --negative "Stay here"; then
	umount -R /mnt 2> /dev/null || true
	reboot
fi