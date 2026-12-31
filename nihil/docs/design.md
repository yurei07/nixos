# Design

Three rules come before everything else:

1. **Hierarchy is made with greys.** Red is never decoration: it only interrupts — a
   failed login, a critical notification, the recording LED, a destructive action — and
   it is never small text: what went wrong is said in ink, with a red LED before it.
2. **Dots are for display.** Doto draws the clock, the big numbers and one-word titles;
   text stays in Space Grotesk, labels in Space Mono. All of it in sentence case: a capital
   to start, and proper names their own (no lowercase-only lines, no capitals-only ones).
3. **The frame is hardware.** Opaque, flat, no shadows; windows sit concentric with it.

| Token     | Hex       | Use                               | On void | On surface | On raised |
|-----------|-----------|-----------------------------------|--------:|-----------:|----------:|
| `void`    | `#000000` | Frame, bar, drawers               |         |            |           |
| `surface` | `#0E0E0E` | Cards inside drawers              |  1.09:1 |            |           |
| `raised`  | `#1A1A1A` | Hover, slider tracks              |  1.21:1 |     1.11:1 |           |
| `line`    | `#2A2A2A` | 1 px lines                        |  1.46:1 |     1.35:1 |    1.21:1 |
| `off`     | `#333333` | LEDs that are off                 |  1.66:1 |     1.53:1 |    1.38:1 |
| `faint`   | `#5E5E5E` | Text of what can't be used now    |  3.24:1 |     2.98:1 |    2.68:1 |
| `muted`   | `#858585` | Metadata, inactive icons          |  5.69:1 |     5.23:1 |    4.72:1 |
| `dim`     | `#A3A3A3` | Secondary text                    |  8.33:1 |     7.65:1 |    6.90:1 |
| `code`    | `#E6E6E6` | Code in notes and Nilo's chat     | 16.83:1 |    15.47:1 |   13.95:1 |
| `ink`     | `#F2F2F2` | Primary text, lit LEDs            | 18.76:1 |    17.24:1 |   15.55:1 |
| `signal`  | `#D71921` | Interrupts only, never small text |  4.05:1 |     3.72:1 |    3.36:1 |

Contrast ratios are WCAG's, measured on the three greys text sits on: every text colour but
`faint`, there for what can't be used now, keeps 4.5:1 on all of them. What something modal
opens over goes under the `scrim`, black at 60%. Fonts: [Doto](https://github.com/oliverlalan/Doto),
[Space Grotesk](https://github.com/floriankarsten/space-grotesk) and Space Mono (all SIL
OFL 1.1), plus JetBrains Mono Nerd Font for the terminal and glyphs. Icons: Colloid in
its grey variant; the shell shows app icons desaturated.

<p align="center">
  <img src="assets/screens/glass/terminal.png" width="720" alt="kitty with fastfetch in dots, the wallpaper blurred and darkened through it, and the frame and the bar in smoked glass.">
</p>

**Smoked glass**, off unless chosen in Preferences, Appearance: the frame, its drawers and every
card, key, tab, row and field in them, Preferences, the desktop's widgets, the lock
screen's field and the login's become dark glass. Behind it is what is really there: the
wallpaper (the output's own render, dot for dot) and, wherever glass can be over one, the
windows, captured live where they are (a drawer out, a notification, a window dragged
under the frame, Preferences). A third of it comes through the smoke. The bevel is clear
and bends it outwards, its colours a little apart where it bends most; the face beyond is
frosted and a little uneven, so the dots come through soft and their light spreads past
them, and the edge glows where something bright is near it; a glint where the light from
the top left catches the edge. Light surfaces (ink, red) frost more, so what is on them
keeps its contrast, and what comes through is never brighter than 0.09 in any channel, so
muted text keeps 4.5:1 over the brightest dots; the hairlines become the glass's own edges,
and a border that says something (focus, the one chosen, an error) stays. The shell draws it
with two shaders (`home/shell/shaders/`) over one texture of what is behind, with its mipmaps
for the frost (`components/Backdrop.qml`); hyprlock draws flat colours, so the lock screen's
glass is made into its background, once per wallpaper (`home/lock/glass.py`), twice in fact:
with the player's panel and without, and the lock shows one or the other as something plays
or stops. The windows
go with it: kitty's background lets a fifth through and a window out of focus a little of
what is behind it, which Hyprland blurs and darkens; without the glass, both are opaque. The
switch reaches the kitties already open and Hyprland (they read their configuration again).

| | |
|:---:|:---:|
| ![The dashboard in smoked glass](assets/screens/glass/dashboard.png) | ![Every workspace in smoked glass](assets/screens/glass/overview.png) |
| The dashboard: the time, what plays, the system and the tasks | Every workspace, with its windows <kbd>SUPER</kbd> <kbd>A</kbd> |
| ![Quick settings in smoked glass](assets/screens/glass/settings.png) | ![Preferences in smoked glass](assets/screens/glass/preferences.png) |
| Quick settings | Preferences, Appearance |

<sub>Every picture, plain and in smoked glass, is in [`docs/assets/screens`](assets/screens)
(the glass ones in `glass/`, the phone's in `android/`); on [nihilshell.com](https://nihilshell.com/) a
switch shows either.</sub>
