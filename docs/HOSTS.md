# Hosts

One machine plus the live ISO. Shared layer: `hosts/common/` — system modules (`base`, `arduino`, `fonts`, `obs`), user modules (`neovim`, `fastfetch`), materials (`mpv` config, wallpapers).

## nixos (`hosts/Nixos`)
- Legion 5 15AGP11 laptop: `eDP-1 2560x1600` scaled 1.6 + `DP-2 2560x1440@144`, user `prizrak`, locale `en_US.UTF-8`, timezone `Europe/Berlin`, keyboard `us,ru` (`grp:alt_shift_toggle`).
- Modules: `gpu` (hybrid AMD iGPU + NVIDIA dGPU, PRIME offload, `linux_6_18`), `laptop` (power-profiles-daemon, suspend-then-hibernate, zram, earlyoom, snapper), `gaming` (gamemode, mangohud).
- Base services: Docker (+autoPrune), Tailscale, Zerotierone, Flatpak, usbmuxd, OpenRGB, GNOME browser connector, UPower; Steam, nix-ld, comma, OBS, Arduino tools.
- Home: GUI/CLI packages, Neovim, fastfetch, mpv config, wallpapers.

## Rule
Machine-specific changes go in `hosts/Nixos/` (or `hosts/common/` if every future machine should have them). `settings.json` holds user, locale, monitors, binds, gestures and programs; the nix files hold everything else.

## Live ISO (`iso/`, not a machine)
The live ISO is built by the same `mkHost` but lives outside `hosts/`; `scripts/check-hosts.sh` evals `nixos` and `iso`. Its installer (`prizrak-install`) generates new hosts in the same pattern — shared `common` imports, `settings.json`, `local.nix`, `home.nix`, `modules/`, `themes` symlink — see [ISO.md](ISO.md).
