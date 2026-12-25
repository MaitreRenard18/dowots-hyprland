# Tooling, Live Verification & Workflow

This repository runs **live** on the user's active Hyprland / Quickshell session. There is
no build step: QML and Lua edits can be tested immediately.

## Live Dev Loop

1. **Quickshell (`qs -c ii`)**:
   - Because `~/.config/quickshell` is symlinked to `dots/.config/quickshell`, saving any
     `.qml` file triggers an automatic reload (`Reloading configuration...` →
     `Configuration Loaded`).
   - Confirm active IPC targets:
     ```bash
     qs -c ii ipc show
     ```
   - ⚠️ **A panel wrapped in a `Loader` (e.g., `AppDrawer`, `WallpaperSelector`, `Cheatsheet`)
     only instantiates its `sourceComponent` when opened!** A clean reload alone does not prove
     the inner QML compiles without runtime errors: **always open and close the panel via IPC
     before inspecting logs**:
     ```bash
     qs -c ii ipc call appDrawer open && sleep 0.5 && qs -c ii ipc call appDrawer close
     qs -c ii log --tail 25
     ```
2. **Hyprland**:
   - After editing `dots/.config/hypr/custom/` or `dots/.config/hypr/hyprland/keybinds.lua`,
     apply changes live:
     ```bash
     hyprctl reload
     ```
   - Inspect a live Hyprland option when debugging:
     ```bash
     hyprctl getoption decoration:blur:enabled
     ```
3. **JSON Translations**:
   - Always validate `fr_FR.json` after editing:
     ```bash
     python3 -c 'import json; json.load(open("dots/.config/quickshell/ii/translations/fr_FR.json"))'
     ```

## Pre-Existing Warnings in `qs -c ii log` (Known Background Noise)

These warnings already occur on a clean tree during every reload and are **not** caused by
your changes:

- `WARN scene: @modules/ii/notificationPopup/NotificationPopup.qml[17:-1]: TypeError: Cannot read property 'enable' of undefined`
- `WARN scene: @modules/ii/bar/BarContent.qml[141:13]: Unable to assign [undefined] to double`
- `WARN scene: QML TranslationReader at @services/Translation.qml[68:5]: Read of .../translations/en_US.json failed: File does not exist.`
- `WARN scene: @modules/common/widgets/ToolbarTabBar.qml[59:9]: Unable to assign [undefined] to QQuickItem*`
- `WARN scene: @modules/ii/sidebarLeft/AiChat.qml[...]: TypeError: Cannot read property 'commandPrefix' of null`

Any warning pointing to a file you created or modified (especially `ReferenceError`,
`Unable to assign`, `Cannot read property`, or `ComponentBehavior: Bound` errors) must be
fixed before finishing.

## Checking Symlinks

Quickly inspect which `~/.config` paths point to this repo:

```bash
find ~/.config -maxdepth 3 -type l -ls 2>/dev/null | grep dowots-hyprland
```

Current known symlinks:
- `~/.config/quickshell` → `dots/.config/quickshell`
- `~/.config/hypr/custom` → `dots/.config/hypr/custom`
- `~/.config/hypr/hyprland/keybinds.lua` → `dots/.config/hypr/hyprland/keybinds.lua`

## Git & Commits

- Main branch: `main` (fork of `end-4/dots-hyprland`).
- Commit style: **Conventional Commits** (`feat(ii): ...`, `fix(ii): ...`, `chore(hypr): ...`,
  `docs: ...`).
- Only commit when explicitly asked by the user; check `git status --short` first to avoid
  staging stray files.
