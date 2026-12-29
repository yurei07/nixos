# Live ISO

A bootable image of this repo's real desktop: Hyprland + NIHIL + Stylix + kitty + zsh + Neovim.
Boot it on any PC, laptop or VM, try everything, then install to disk with one command.
Nothing on the machine's disks is touched until the installer's explicit confirmation.

## Build

```bash
nix build .#iso
# or: nix build .#nixosConfigurations.iso.config.system.build.isoImage
```

The image lands in `result/iso/*.iso` (zstd-compressed squashfs, UEFI and BIOS bootable).

## Download a prebuilt image

GitHub Actions builds the ISO on every push to `main` (`.github/workflows/iso.yml`):
repo → Actions → the latest `iso` run → Artifacts → `prizrak-live-iso` (kept 90 days).
Tagged builds (`iso-*`) also attach it to the Release; if it arrived in parts,
`cat prizrak-live.iso.part-* > prizrak-live.iso` and check `SHA256SUMS`.

## Try it in QEMU

```bash
nix run .#iso-vm            # uses result/iso/*.iso, KVM, 4 GB RAM
nix run .#iso-vm -- /path/to/image.iso
```

For UEFI instead of BIOS, run qemu with `-bios ${OVMF.fd}/FV/OVMF.fd` yourself.

## Write it to a USB stick

```bash
sudo dd if=result/iso/nixos-prizrak-live-*.iso of=/dev/sdX bs=4M status=progress oflag=sync
```

The image is isohybrid: `dd` to the whole disk (not a partition) is enough.

## What you get at boot

- Direct login into the live session: user `live`, no password, no greeter wait
  (greetd `initial_session`; after logout the NIHIL greeter is there).
- Universal graphics: modesetting + Mesa, no NVIDIA pinning, no fixed monitor names;
  common outputs (eDP-1, DP-1, HDMI-A-1, Virtual-1) are preconfigured, others just work.
- NetworkManager (`nmtui`, the bar applet), zram, partitioning tools
  (parted, gptfdisk, dosfstools, e2fsprogs, btrfs-progs), gum, fzf, gparted.
- A welcome/keybinds screen on first start, and any time via `prizrak-help`,
  SUPER + F1 or the launcher. The keys shown are `iso/settings.json`'s own.
- `~/nixos-config`: a writable copy of this flake, made at session start, with the
  locked inputs embedded in the image — eval and install work offline where possible.
- The live system is ephemeral: everything resets at reboot. No SSH (empty passwords).

## Install: `prizrak-install`

One command (also a launcher entry, "Install Prizrak NixOS"). A gum TUI that:

1. Checks UEFI, the live media and the network (offers `nmtui`, or continue offline).
2. Asks: profile (laptop/desktop), hostname and host directory, username, password
   (hashed with `mkpasswd -m sha-512`), locale, time zone, keyboard layout.
3. Asks: GPU — AMD, Intel, NVIDIA (open or proprietary, stable/beta branch, kernel
   pinned to 6.18 as on `pc`), hybrid (prime offload, bus IDs auto-detected), VM/generic;
   laptop tweaks, gaming extras, optional packages.
4. Asks: target disk (the live USB is never listed), ext4 or btrfs with subvolumes
   (@, @home, @nix, @log, zstd), optional swapfile. Shows `lsblk`, demands the disk
   path typed back plus a confirmation before anything is erased.
5. Generates `hosts/<Name>/` in the copied flake, exactly in the pattern of
   `hosts/Prizrak` and `hosts/PC`: `settings.json` (real binds, detected outputs and
   fingerprint reader), `local.nix`, `home.nix`, `modules/gpu.nix` (+ `laptop.nix`,
   `gaming.nix`), `hardware-configuration.nix` from `nixos-generate-config --root /mnt`,
   `themes` symlink. The flake discovers the new host by itself.
6. Runs `nix eval` on the new host — a failure stops before installing, with the
   config left in place to fix — then `nixos-install --flake`, copies the flake to
   `/etc/nixos` on the new system, carries over the Wi-Fi connection, offers reboot.

The installed system is this repo's desktop: same shared base, NIHIL, Stylix theme,
Neovim and fastfetch modules, wallpapers; `nihil rebuild` works out of the box.

## Layout

```text
iso/
├── settings.json            # live machine: user live, generic outputs, real binds
├── hardware-configuration.nix
├── local.nix                # CD base, universal GPU, autologin, tools, embedded flake
├── home.nix                 # live home: neovim/fastfetch modules, packages, setup service
├── welcome.nix              # prizrak-welcome / prizrak-help, first-boot autostart
├── installer.nix            # prizrak-install wrapper, desktop entry
├── prizrak-install.sh       # the installer itself
└── themes -> ../hosts/Prizrak/themes
```

`iso/` is built by the same `mkHost` as the real hosts, but it is not a machine in
`hosts/`: `scripts/check-hosts.sh` still checks only `nixos` and `pc`.