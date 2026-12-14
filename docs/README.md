<img width="100%" src="assets/banner.svg" alt="NixOS"/>

<div align="center">

<img src="https://img.shields.io/badge/NixOS-flakes-D71921?style=flat-square&labelColor=000000" alt="NixOS flakes">
<img src="https://img.shields.io/badge/WM-Hyprland-ffffff?style=flat-square&labelColor=000000" alt="Hyprland">
<img src="https://img.shields.io/badge/shell-NIHIL-8A8A8A?style=flat-square&labelColor=000000" alt="NIHIL">
<img src="https://img.shields.io/badge/shell-zsh-8A8A8A?style=flat-square&labelColor=000000" alt="zsh">
<img src="https://img.shields.io/badge/editor-Neovim-8A8A8A?style=flat-square&labelColor=000000" alt="Neovim">

</div>

<img width="100%" src="assets/divider.svg" alt=""/>

### ABOUT

My personal NixOS setup, written as a flake.
The whole system (desktop, terminal, editor and tools) is described in code, so it can be rebuilt on any machine with one command.

| | |
|:--|:--|
| **OS** | NixOS (flakes) |
| **WM** | Hyprland (Lua config) |
| **Shell / bar** | [NIHIL](https://github.com/poligle/Nihil-Shell) on quickshell, vendored in-tree at `nihil/` |
| **Terminal** | kitty |
| **Shell** | zsh |
| **Editor** | Neovim |
| **Media** | mpv |

<img width="100%" src="assets/divider.svg" alt=""/>

### GALLERY

<p align="center">
  <img width="100%" src="assets/nixos/desktop-2.png" alt="Desktop 1"/>
</p>

<img width="100%" src="assets/divider.svg" alt=""/>

### STRUCTURE

```text
.
├── flake.nix                # entry point: NIHIL (vendored) + all hosts
├── flake.lock               # pinned flake inputs
├── hosts/
│   ├── common/              # shared layer for both machines
│   │   ├── modules/         # base, arduino, fonts, obs
│   │   ├── user-modules/    # neovim, fastfetch
│   │   └── materials/       # mpv config, wallpapers
│   ├── Prizrak/             # laptop (nixos): eDP-1, nilo, fingerprint
│   │   ├── settings.json    # user, locale, keyboard, monitors, binds, gestures, programs
│   │   ├── hardware-configuration.nix
│   │   ├── local.nix        # machine-only services
│   │   ├── home.nix         # user packages
│   │   ├── modules/         # gpu, laptop
│   │   └── themes/kanso-zen.nix
│   └── PC/                  # desktop (pc): DP-1 + HDMI-A-1, NVIDIA
│       ├── settings.json
│       ├── hardware-configuration.nix
│       ├── local.nix
│       ├── home.nix
│       ├── modules/         # gpu
│       └── themes -> ../Prizrak/themes
├── iso/                     # live ISO: the same desktop, bootable anywhere (docs/ISO.md)
│   ├── settings.json        # live machine: user live, generic outputs, real binds
│   ├── local.nix            # CD base, universal GPU, autologin, embedded flake
│   ├── home.nix             # live home + first-boot setup
│   ├── welcome.nix          # prizrak-welcome / prizrak-help
│   ├── installer.nix        # prizrak-install wrapper + desktop entry
│   └── prizrak-install.sh   # interactive installer: asks, plans, generates hosts/<Name>
├── nihil/                   # NIHIL itself, vendored via git subtree
│   ├── modules/             # system modules: settings, locale, binds, cli, ...
│   ├── home/                # Hyprland, the shell, zsh, sounds
│   ├── greeter/, installer/, wallpapers/, sounds/, docs/
│   └── ...
├── scripts/                 # check-hosts.sh, update-pc.sh
└── docs/                    # this README, HOSTS.md, ISO.md, LICENSE, assets
```

<img width="100%" src="assets/divider.svg" alt=""/>

### REBUILDING

```bash
nihil rebuild          # build and switch with nh (as sudo)
nihil check            # validate settings.json
nihil generations      # list generations, rollback with: nihil switch N
```

Everything machine-specific lives in `hosts/<name>/` (`Prizrak` = `nixos`, `PC` = `pc`): change `settings.json` (or the nix files), rebuild, done. The keys for NIHIL's actions are the machine's own, listed in `settings.json` under `binds`.

### LIVE ISO

```bash
nix build .#iso        # bootable image of this desktop, in result/iso/
nix run .#iso-vm       # try it in QEMU
```

Boot it on any machine: direct login into Hyprland + NIHIL, a welcome/keybinds screen,
a writable copy of this flake in `~/nixos-config`, and `prizrak-install` — an interactive
installer that generates a new `hosts/<Name>/` and installs it. Details: [ISO.md](ISO.md).

### UPDATING

```bash
cd /etc/nixos
nix flake update       # refresh GitHub inputs (nixpkgs, home-manager, stylix, ...)
git subtree pull --prefix nihil --squash https://github.com/poligle/Nihil-Shell nihil   # new NIHIL
nihil rebuild
```

<img width="100%" src="assets/divider.svg" alt=""/>

### CREDITS

- [NIHIL](https://github.com/poligle/Nihil-Shell) by poligle — the desktop this machine runs
- [Hyprland](https://hyprland.org)
- NixOS and Home Manager communities

<img width="100%" src="assets/divider.svg" alt=""/>
