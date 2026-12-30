# Hyprland Configuration (Lua)

Hyprland configuration lives in [dots/.config/hypr/](../../dots/.config/hypr/) and uses a
**Lua** config engine (`hyprland.lua`) rather than classic `.conf` files.

## Load Order (`hyprland.lua`)

[dots/.config/hypr/hyprland.lua](../../dots/.config/hypr/hyprland.lua) sources files in order:

1. `hyprland.lib`, `hyprland.services`
2. `hyprland.env` then `custom.env` (if present)
3. `hyprland.execs`, `hyprland.general`, `hyprland.rules`, `hyprland.colors`, `hyprland.keybinds`
4. `custom.execs`, `custom.general`, `custom.rules`, `custom.keybinds` (if present)
5. `workspaces`, `monitors` (nwg-displays)
6. `hyprland.shellOverrides.main`

## ⚠️ Critical Trap: Partial Symlinks to `~/.config/hypr/`

On the user's machine:
- `~/.config/hypr/custom` → **symlink** to `dots/.config/hypr/custom`
- `~/.config/hypr/hyprland/keybinds.lua` → **symlink** to `dots/.config/hypr/hyprland/keybinds.lua`
- `~/.config/hypr/hyprland/rules.lua`, `general.lua`, `env.lua`, `execs.lua` → **local copies,
  NOT symlinked!**

**Consequence:**
- Any `hl.layer_rule`, `hl.window_rule`, or setting added **only** to
  `dots/.config/hypr/hyprland/rules.lua` or `general.lua` will **not be loaded** on
  `hyprctl reload`.
- **Rule of thumb**: always put live rules/overrides in `dots/.config/hypr/custom/`
  (`rules.lua`, `general.lua`, `keybinds.lua`…), and mirror them into
  `dots/.config/hypr/hyprland/` if they belong in the base repository config.

## Keybinds (`keybinds.lua` & `custom/keybinds.lua`)

Lua API: `hl.bind("<COMBO>", <dispatcher>, { description = "...", release = true, locked = true, repeating = true })`.
Quickshell bindings invoke `hl.dsp.global("quickshell:<GlobalShortcutName>")` or
`hl.dsp.exec_cmd("qs -c $qsConfig ipc call <target> <fn>")`.

### Main Active Shell Shortcuts

| Shortcut | Action | File |
| -------- | ------ | ---- |
| `SUPER` (on release) | Toggle search bar / Overview (`search toggle`) | `hyprland/keybinds.lua` |
| `SUPER + Space` | Toggle GNOME-style app menu (`quickshell:appDrawerToggle`) | `hyprland/keybinds.lua` |
| `SUPER + Tab` | Toggle workspace overview (`quickshell:overviewWorkspacesToggle`) | `hyprland/keybinds.lua` |
| `SUPER + V` / `SUPER + Period` | Clipboard history / Emojis in Overview | `hyprland/keybinds.lua` |
| `SUPER + A` / `B` / `O` | Left sidebar (`sidebarLeftToggle`) | `hyprland/keybinds.lua` |
| `SUPER + N` | Right sidebar (`sidebarRightToggle`) | `hyprland/keybinds.lua` |
| `SUPER + Slash` | Cheatsheet (`cheatsheetToggle`) | `hyprland/keybinds.lua` |
| `SUPER + G` | Widget overlay (`overlayToggle`) | `hyprland/keybinds.lua` |
| `CTRL + SUPER + T` | Wallpaper selector (`wallpaperSelectorToggle`) | `hyprland/keybinds.lua` |
| `CTRL + SUPER + P` | Cycle panel family (`ii` ↔ `waffle`) | `hyprland/keybinds.lua` |
| `CTRL + SUPER + R` | Restart Quickshell (`killall ydotool qs quickshell; qs -c $qsConfig &`) | `hyprland/keybinds.lua` |
| `ALT + Tab` / `ALT + SHIFT + Tab` | Cycle next / previous window | `custom/keybinds.lua` |
| `SUPER + SHIFT + [1..0]` (`code:10..19` + numpad) | Move active window to workspace 1..10 (AZERTY-safe) | `custom/keybinds.lua` |

### ⚠️ French AZERTY Keyboard (`kb_layout = "fr"`)

On French AZERTY layouts, the top number row emits `&`, `é`, `"`, `'`… instead of `1..0`.
Always use raw keycodes `code:10`–`code:19` (and `87, 88, 89, 83, 84, 85, 79, 80, 81, 90`
for numpad), as done in [custom/keybinds.lua](../../dots/.config/hypr/custom/keybinds.lua).

Before adding any new `SUPER + ...` shortcut, check for conflicts:
```bash
grep -rn "hl\.bind" dots/.config/hypr/ | grep -i "SUPER"
```

## Layer Rules (`hl.layer_rule`) for Quickshell

In [hyprland/rules.lua](../../dots/.config/hypr/hyprland/rules.lua), all `quickshell:.*`
surfaces inherit:

```lua
hl.layer_rule({ match = { namespace = "quickshell:.*" }, blur_popups = true })
hl.layer_rule({ match = { namespace = "quickshell:.*" }, blur = true })
hl.layer_rule({ match = { namespace = "quickshell:.*" }, ignore_alpha = 0.79 })
```

⚠️ **Dynamic `ignore_alpha` with `xray = true` (parasitic white pixels on rounded corners)**:
with `xray = true` over a bright wallpaper, any gap between `ignore_alpha` (`0.79`) and the
panel's actual interior opacity (`1 - Appearance.backgroundTransparency`, e.g. `~0.94`) lets
anti-aliased `border-radius` edge pixels in `(0.79, 0.94)` trigger full `xray` wallpaper blur
and produce bright speckles. [shell.qml](../../dots/.config/quickshell/ii/shell.qml) keeps
`ignore_alpha` dynamically synced to `(1 - Appearance.backgroundTransparency) - 0.012` (or
`1.0` when transparency is disabled) via `hl.layer_rule` / `:set_enabled(false)`, and
re-applies it on Hyprland `configreloaded` events.

For a fullscreen overlay that drives its own QML entrance animation (such as
`quickshell:appDrawer` or `quickshell:session`), add rules to both
[custom/rules.lua](../../dots/.config/hypr/custom/rules.lua) **and**
[hyprland/rules.lua](../../dots/.config/hypr/hyprland/rules.lua):

```lua
hl.layer_rule({ match = { namespace = "quickshell:appDrawer" }, blur = true })
hl.layer_rule({ match = { namespace = "quickshell:appDrawer" }, no_anim = true })
hl.layer_rule({ match = { namespace = "quickshell:appDrawer" }, ignore_alpha = 0 })
```

- `no_anim = true` avoids fighting the QML `opacity` + `scale` entrance animation.
- `ignore_alpha = 0` ensures Hyprland blur still applies if auto-transparency dips below
  `0.79`; when the panel turns 100% opaque (`alpha = 1`, Transparency disabled), blur is
  completely hidden automatically.

## Personal Hardware & App Overrides (`custom/`)

- [custom/general.lua](../../dots/.config/hypr/custom/general.lua): `kb_layout = "fr"`,
  `on_focus_under_fullscreen = 1`, `cm_auto_hdr = 0`, `direct_scanout = 2`, `corsair-harpoon`
  mouse with `accel_profile = "flat"`, and unsets default 3-finger `swipe -> move` gesture.
- **Touchpad 3-finger media controls**:
  - **Continuous vertical swipe → smooth volume**: [custom/scripts/touchpad_volume_gesture.py](../../dots/.config/hypr/custom/scripts/touchpad_volume_gesture.py)
    (started via [custom/execs.lua](../../dots/.config/hypr/custom/execs.lua)) reads
    `LIBINPUT_EVENT_GESTURE_SWIPE_UPDATE` directly via `libinput.so.10` (`lucas` is in the
    `input` group) and adjusts PipeWire volume in smooth 1% steps up to 100%.
  - **3-finger tap → play/pause**: [custom/keybinds.lua](../../dots/.config/hypr/custom/keybinds.lua)
    binds `mouse:274` (`BTN_MIDDLE`) with `device = { inclusive = true, list = { "elan1200:00-04f3:30f7-touchpad" } }`
    to `playerctl play-pause` (consumes touchpad middle-click while keeping mouse middle-click intact).
- [custom/variables.lua](../../dots/.config/hypr/custom/variables.lua): `terminal = "kitty -1"`,
  `fileManager = "nautilus"`, `codeEditor = "code"`, `textEditor = "vesktop"`.
- [custom/env.lua](../../dots/.config/hypr/custom/env.lua): `TERMINAL = "kitty"`.
