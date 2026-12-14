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
# shellcheck disable=SC2034  # used when the host configuration is generated
hash=$(mkpasswd -m sha-512 "$password")
password="" again=""

say "Region"
locale=$(gum choose --header "Locale" en_US.UTF-8 ru_RU.UTF-8 de_DE.UTF-8 es_ES.UTF-8 fr_FR.UTF-8 it_IT.UTF-8 pt_BR.UTF-8 Other) || exit 0
if [ "$locale" = Other ]; then
	until [[ $locale =~ ^[a-z]{2}_[A-Z]{2}\.UTF-8$ ]]; do
		locale=$(gum input --header "Locale (ll_CC.UTF-8)" --placeholder "pl_PL.UTF-8") || exit 0
	done
fi
# shellcheck disable=SC2034  # used when the host configuration is generated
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

echo
gum style --border rounded --padding "1 2" --foreground 15 \
	"Profile:   $profile" \
	"Host:      $hostname (hosts/$hostdir)" \
	"User:      $username${fullname:+ ($fullname)}" \
	"Locale:    $locale" \
	"Time zone: $zone" \
	"Keyboard:  $layout"
dim "GPU, options, disk and installation come next. Nothing was changed."