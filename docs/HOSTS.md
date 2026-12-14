# Hosts

Shared layer: `hosts/common/` — system modules (`base`, `arduino`, `fonts`, `obs`), user modules (`neovim`, `fastfetch`), materials (`mpv` config, wallpapers).

## Common (both hosts)
- User: `Prizrak`, locale `en_US.UTF-8`, timezone `Europe/Berlin`, keyboard `us,ru` (`grp:alt_shift_toggle`).
- Base services: Docker (+autoPrune), Tailscale, Zerotierone, Flatpak, usbmuxd, OpenRGB, GNOME browser connector, UPower, SSH.
- Programs: Steam, nix-ld, comma (nix-index-database), nh, direnv (nix-direnv), statix, nix-du, adb/android-tools (package), OBS, Arduino tools/fonts, gamemode/mangohud.
- Maintenance: fwupd, fstrim, weekly nix GC.
- Home: shared CLI/GUI baseline (browser/media/utility packages), Neovim, fastfetch, mpv config, wallpapers.

## nixos (`hosts/Prizrak`)
- Laptop (`eDP-1 1920x1080`), `nilo.enable=true`, `fingerprint=true`.
- Modules: `gpu` (AMD Vega 8/amdgpu), `laptop` (power-profiles/logind lid, wifi powersave, zram, earlyoom).
- Host-only packages: `rnote`, `php84Packages.composer`.

## pc (`hosts/PC`)
- Desktop (`DP-1 2560x1440@165`, `HDMI-A-1 2560x1080@180`, transform 1), `nilo.enable=false`, `fingerprint=false`.
- Modules: `gpu` (NVIDIA RTX 3070 Ti, proprietary, `linux_6_18`, open kernel module, power management/persistenced, 32-bit graphics).

## Rule
When adding a package/service, decide scope first: common, `nixos`-only, or `pc`-only. Keep common changes in both hosts (or a shared module) and record intentional differences here.

## Live ISO (`iso/`, not a machine)
The live ISO is built by the same `mkHost` but lives outside `hosts/`; `scripts/check-hosts.sh` checks only `nixos` and `pc`. Its installer (`prizrak-install`) generates new hosts in exactly the pattern above — shared `common` imports, `settings.json`, `local.nix`, `home.nix`, `modules/`, `themes` symlink — see [ISO.md](ISO.md).
