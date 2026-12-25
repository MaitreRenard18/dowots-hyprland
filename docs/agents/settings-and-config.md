# Settings, JSON Config & i18n

## Config Schema (`Config.qml` ↔ `config.json`)

- **Schema & defaults**:
  [dots/.config/quickshell/ii/modules/common/Config.qml](../../dots/.config/quickshell/ii/modules/common/Config.qml)
  (`Singleton` using `FileView` + `JsonAdapter`).
- **User runtime file**: `~/.config/illogical-impulse/config.json` (outside the git repo,
  live-watched with `watchChanges: true` and `readWriteDelay = 50 ms`).
- Writing to `Config.options.<key>` automatically persists to disk and reactively updates
  every QML binding.

### Notable Settings on This Machine

| Key (`Config.options.*`) | Typical value / role |
| ------------------------ | -------------------- |
| `panelFamily` | `"ii"` (illogical-impulse, active) or `"waffle"` |
| `appearance.transparency.enable` | **Global panel Transparency / Blur switch** (*Quick* tab). Controls `Appearance.backgroundTransparency` (`0` when `false` → opaque panels with no blur). |
| `appearance.transparency.automatic` | Computes `autoBackgroundTransparency` from wallpaper vibrancy (`ColorQuantizer`) and sets `contentTransparency = 0.9`. |
| `lock.blur.enable` | ⚠️ **Lock screen only** (`InterfaceConfig.qml` → *Lock* → *Style: Blurred*). Do **not** confuse with `appearance.transparency.enable`. |
| `dock.enable` | `false` by default on this machine (the dock is still wired to `AppDrawer`). |
| `dock.pinnedApps` | List of `.desktop` IDs pinned to the dock, managed by `TaskbarApps.togglePin(appId)`. |
| `background.desktop.*` | Interactive desktop grid (`enable`, `showFiles` for `~/Desktop`, `iconSize`, `cellWidth`/`cellHeight`, `pinnedApps`, `positions`), managed by `DesktopIcons` and exposed in `BackgroundConfig.qml`. |
| `launcher.pinnedApps` | List of `.desktop` IDs pinned to the launcher (`LauncherApps`). |
| `overview.*` | Overview workspace grid (`rows: 2`, `columns: 5`, `scale: 0.18`). |
| `search.prefix.*` | Search bar prefixes (`/`, `>`, `;`, `:`, `=`, `$`, `?`). |
| `apps.terminal` | `"kitty -1"` — used to run `.desktop` entries with `runInTerminal: true`. |
| `language.ui` | `"auto"` (follows `Qt.locale().name`, currently `en_US` on this machine) or an explicit locale code (`"fr_FR"`, `"en_US"`…). |

### Adding a New Config Option

1. Add the typed property inside the appropriate `JsonObject` in
   [Config.qml](../../dots/.config/quickshell/ii/modules/common/Config.qml) with a sensible
   default (Quickshell merges new keys into existing `config.json` cleanly).
2. Expose a control in the matching page under `modules/settings/`:
   - [QuickConfig.qml](../../dots/.config/quickshell/ii/modules/settings/QuickConfig.qml) (*Quick*: theme, palette, transparency, bar position)
   - [GeneralConfig.qml](../../dots/.config/quickshell/ii/modules/settings/GeneralConfig.qml) (*General*)
   - [BarConfig.qml](../../dots/.config/quickshell/ii/modules/settings/BarConfig.qml) (*Bar*)
   - [BackgroundConfig.qml](../../dots/.config/quickshell/ii/modules/settings/BackgroundConfig.qml) (*Background*)
   - [InterfaceConfig.qml](../../dots/.config/quickshell/ii/modules/settings/InterfaceConfig.qml) (*Interface*: dock, lock, notifications, overlay, overview…)
   - [ServicesConfig.qml](../../dots/.config/quickshell/ii/modules/settings/ServicesConfig.qml) (*Services*)
   - [AdvancedConfig.qml](../../dots/.config/quickshell/ii/modules/settings/AdvancedConfig.qml) (*Advanced*)
   - All hosted by [settings.qml](../../dots/.config/quickshell/ii/settings.qml) (`Config.readWriteDelay = 0`).

## Internationalization (`Translation.qml`)

- **Service**: [services/Translation.qml](../../dots/.config/quickshell/ii/services/Translation.qml).
- **Usage**: `Translation.tr("English source string")`.
  - Source strings in QML are always **English** (returned as-is for `en_US` or missing keys).
  - For every new UI string, add its French translation to
    [translations/fr_FR.json](../../dots/.config/quickshell/ii/translations/fr_FR.json)
    (grep first to avoid duplicate JSON keys).
  - Validate JSON syntax after every edit:
    ```bash
    python3 -c 'import json; d=json.load(open("dots/.config/quickshell/ii/translations/fr_FR.json")); print("OK:", len(d))'
    ```
- **Log note**: the warning `Read of ~/.config/illogical-impulse/translations/en_US.json failed: File does not exist`
  is **normal and pre-existing** (it checks for optional user-generated overrides).
