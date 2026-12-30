# Quickshell Architecture (`ii`)

The desktop shell lives in [dots/.config/quickshell/ii/](../../dots/.config/quickshell/ii/).
The user runs the **`ii`** panel family (`Config.options.panelFamily === "ii"`).

## Lifecycle & Panel Loading

1. [shell.qml](../../dots/.config/quickshell/ii/shell.qml) (`ShellRoot`) boots core services
   (`MaterialThemeLoader`, `Hyprsunset`, `Cliphist`, `Wallpapers`, `Updates`…) and mounts the
   active panel family through `LazyLoader`.
2. [IllogicalImpulseFamily.qml](../../dots/.config/quickshell/ii/panelFamilies/IllogicalImpulseFamily.qml)
   registers each panel inside a `PanelLoader` (`AppDrawer`, `Bar`, `VerticalBar`, `Dock`,
   `Overview`, `SidebarLeft`, `SidebarRight`, `SessionScreen`, `WallpaperSelector`, `Cheatsheet`,
   `Lock`, `Overlay`…).
3. [GlobalStates.qml](../../dots/.config/quickshell/ii/GlobalStates.qml) holds global open/closed
   booleans (`appDrawerOpen`, `overviewOpen`, `sidebarLeftOpen`, `sidebarRightOpen`,
   `wallpaperSelectorOpen`, `sessionOpen`, `screenLocked`, `barOpen`…).

### Standard Pattern for On-Demand Panels

A fullscreen or modal panel (e.g., `AppDrawer`, `SessionScreen`, `WallpaperSelector`) uses:

- A root `Scope` (always loaded by `IllogicalImpulseFamily`) containing:
  - a `Loader { active: GlobalStates.<panel>Open }` that mounts the `PanelWindow` only while
    open (zero idle overhead, clean state reset on every open);
  - an `IpcHandler { target: "<name>" }` exposing `toggle()`, `open()`, `close()`;
  - `GlobalShortcut` entries (`<name>Toggle`, `<name>Open`, `<name>Close`) bound in Hyprland
    via `hl.dsp.global("quickshell:<name>Toggle")`.
- Mutual exclusion: `AppDrawer` watches `GlobalStates.onScreenLockedChanged` and
  `onOverviewOpenChanged` so it closes automatically when the screen locks or Overview opens
  (and vice versa).

### `PanelWindow`, Wayland Layer Shell & Focus

- `exclusionMode: ExclusionMode.Ignore` for fullscreen overlays (does not reserve workspace space).
- `WlrLayershell.namespace: "quickshell:<name>"`: **must match** Hyprland's `hl.layer_rule`.
- `WlrLayershell.layer`: `WlrLayer.Overlay` (above the bar, e.g., `AppDrawer`, `SessionScreen`,
  `WallpaperSelector`) or `WlrLayer.Top` (`Overview`).
- `WlrLayershell.keyboardFocus`:
  - `WlrKeyboardFocus.Exclusive` for fullscreen modals with a clickable backdrop (`AppDrawer`,
    `SessionScreen`): captures keyboard input immediately without relying on `GlobalFocusGrab`.
  - `WlrKeyboardFocus.OnDemand` + `GlobalFocusGrab.addDismissable(window)` for partial overlays
    where outside clicks are intercepted by Hyprland (`Overview`, `Cheatsheet`, `WallpaperSelector`).
- Multi-monitor targeting:
  `Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]`.

## Key Services (`services/`)

| Service | Purpose |
| ------- | ------- |
| `AppSearch` | Deduplicated `AppSearch.list` from `DesktopEntries.applications.values`, fuzzy search `fuzzyQuery(query)` (`Fuzzy` / `Levendist`), icon resolution `guessIcon(appId)` |
| `LauncherSearch` | Unified Overview search (prefixes `/`, `>`, `;`, `:`, `=`, `$`, `?`), `mainRegisteredCategories` (Freedesktop categories) |
| `LauncherApps` | Launcher pinning (`Config.options.launcher.pinnedApps`) |
| `TaskbarApps` | Running + dock-pinned apps (`isPinned`, `togglePin` on `Config.options.dock.pinnedApps`) |
| `DesktopIcons` | Interactive desktop grid items: pinned apps (`Config.options.background.desktop.pinnedApps`), optional `~/Desktop` files/`.desktop` entries, persisted grid positions (`positions`), collision swap, sort, and launching |
| `HyprlandData` | Live monitors, workspaces, and windows (`windowList`, `windowByAddress`, `monitors`) |
| `GlobalFocusGrab` | Shared `HyprlandFocusGrab` across `persistent` and `dismissable` windows |
| `Translation` | JSON i18n lookup (`Translation.tr(...)`) |

### Launching a `DesktopEntry` or Desktop Action

Never rely solely on `entry.execute()`: terminal apps (`runInTerminal: true`) must run inside
the configured terminal:

```qml
if (!entry.runInTerminal) {
    entry.execute();
} else {
    Quickshell.execDetached([
        "bash", "-c",
        `${Config.options.apps.terminal} -e '${StringUtils.shellSingleQuoteEscape(entry.command.join(' '))}'`
    ]);
}
```

For icons: `Quickshell.iconPath(entry.icon || AppSearch.guessIcon(entry.id), "application-x-executable")`.

## Key `ii` Modules

- **`modules/ii/appDrawer/`** (added in this repo):
  - `AppDrawer.qml`: `Scope`, `Loader`, `PanelWindow` (`quickshell:appDrawer`, background
    `Appearance.colors.colLayer0`), `IpcHandler` (`appDrawer`), `GlobalShortcut` (`appDrawerToggle/Open/Close`).
  - `AppDrawerContent.qml`: MD3 search bar with shape badge, dynamic Freedesktop category
    chips, adaptive paginated grid (4–7 columns × 3–4 rows), side chevrons + pagination dots,
    full keyboard navigation, touchpad/mouse wheel accumulator, and opaque borderless in-window
    context menu.
  - `AppDrawerItem.qml`: `RippleButton` tile with hover zoom, `IconImage`, 2-line label,
    `StyledToolTip` (`name + comment`), right-click → context menu.
- **`modules/ii/overview/`**: `Overview.qml`, `SearchWidget.qml` (no drop shadow),
  `SearchBar.qml` (transparent `ToolbarTextField` + `apps` button switching to AppDrawer).
- **`modules/ii/bar/` & `verticalBar/`**: `AppDrawerButton.qml` placed next to
  `LeftSidebarButton` in `BarContent.qml` and `VerticalBarContent.qml`.
  Note: both buttons are `RippleButton`s inside `barLeftSideMouseArea` (`FocusedScrollMouseArea`);
  their internal `MouseArea` consumes clicks so they do not toggle the left sidebar.
- **`modules/ii/background/desktop/`** (added in this repo):
  - `DesktopGrid.qml`: snap-to-grid interactive desktop mounted inside `Background.qml`
    (`WlrLayer.Bottom`, visible on all workspaces behind windows, hidden on lockscreen),
    bar-aware insets, dynamic cell sizing (`iconSize + 56` × `iconSize + 76`), drag preview,
    opaque borderless MD3 context menus (item & empty desktop).
  - `DesktopIconItem.qml`: single-click select, double-click launch, offset-based drag (preserves
    declarative `x`/`y` bindings), `MultiEffect` icon shadow, white text with subtle `Text.Outline`
    (`rgba(0,0,0,0.2)`) + `MultiEffect` drop shadow at rest, and row-0 tooltip positioned below
    the tile so it never hides behind the top bar.
- **`modules/ii/dock/`**: `Dock.qml` (disabled by default in `config.json`); its `apps` button
  toggles `GlobalStates.appDrawerOpen` (right-click → `overviewOpen`).

## ⚠️ Qt6 / QML Pitfalls Encountered

1. **`pragma ComponentBehavior: Bound`**:
   - Every `Repeater`/`ListView`/`GridView` delegate must declare
     `required property var modelData` and/or `required property int index`.
   - Never use `parent.parent.someProp` inside a `contentItem`: give the parent component an
     explicit `id:` and reference `myButton.someProp`.
2. **Centering inside a `RowLayout` with a max width**:
   - Putting `Layout.maximumWidth: 1240` on a child of `RowLayout { Layout.fillWidth: true }`
     does **not** center it on wide screens: `RowLayout` left-aligns the group.
   - **Fix**: place `Layout.alignment: Qt.AlignHCenter` and `Layout.maximumWidth` on the
     **parent `RowLayout`**, and leave the middle child with plain `Layout.fillWidth: true`.
3. **Wayland touchpad scrolling on a paginated `ListView`**:
   - A horizontal `ListView` with `interactive: true` consumes tiny touchpad `pixelDelta`/`angleDelta`
     events, nudges `contentX` slightly, and snaps back unless dragged past 50% of page width.
   - **Fix** (used in `AppDrawerContent.qml`): set `interactive: false`,
     `highlightMoveVelocity: -1`, `highlightMoveDuration: 280`, and overlay a `MouseArea`
     (`z: 10`, `acceptedButtons: Qt.NoButton` so clicks and hovers pass through) calling
     `handleWheel()`: accumulate the dominant axis (X or Y, supporting both 2-finger horizontal
     swipes and vertical scrolling), trigger at `±40` (mouse detent = `±120` → instant; touchpad
     → effortless), lock with `wheelCooldown` (280 ms) to ignore momentum tail, and reset stale
     partials with `wheelResetTimer` (150 ms).
4. **Clicking empty space inside a `ListView`**:
   - A `ListView` may swallow clicks on empty areas instead of passing them to a backdrop
     `MouseArea`. Add a `MouseArea` behind the `Grid` inside each page delegate to dismiss on
     empty-space clicks.
5. **Context menus inside a fullscreen `PanelWindow`**:
   - Native Wayland popups (`Menu` / `PopupWindow`) can misposition or fight focus inside an
     `Exclusive` layer surface. An in-window overlay (`z: 100`, positioned via
     `mapToItem(null, event.x, event.y)` clamped within `root`) is 100% reliable.
6. **`WidgetCanvas` in `Background.qml` is a fullscreen `MouseArea`**:
   - `WidgetCanvas.qml` inherits `MouseArea` (used by `OverlayContent.qml` for `onClicked`),
     so placing it above `DesktopGrid` without `acceptedButtons: Qt.NoButton` lets hover pass
     through while silently swallowing all left clicks, double clicks, and drags. Keep
     `acceptedButtons: Qt.NoButton` on `widgetCanvas` in `Background.qml` (child widgets keep
     their own `MouseArea`s).
7. **Binding loops on wrapped `Text` containers**:
   - Never bind a parent `Rectangle`'s `height` to a wrapped child `Text`'s `implicitHeight`
     while the child uses `anchors.fill: parent`; Qt6 emits `Binding loop detected for property "height"`.
8. **`RippleButton` hover flash, centering, and `StyledSwitch` bindings**:
   - Never use literal `"transparent"` (`#00000000`) as `colBackground` on a `RippleButton` or
     color-animated `Rectangle`: `ColorAnimation` interpolates RGB through black, causing a dark
     flicker on hover. Always use `ColorUtils.transparentize(<hoverColor>, 1)`.
   - `RippleButton` (inheriting Qt `Button`) ignores `anchors.centerIn: parent` on `contentItem`
     and applies default button padding. For centered pill/icon buttons, set `padding: 0` on
     `RippleButton` and `anchors.fill: parent` + `horizontalAlignment: Text.AlignHCenter` +
     `verticalAlignment: Text.AlignVCenter` on its `StyledText`/`MaterialSymbol` `contentItem`.
   - When binding a `Repeater` to a frequently updated reactive list (e.g., Bluetooth/Wi-Fi scan
     results or PipeWire nodes), wrap the array in `ScriptModel { values: ... }` so delegates are
     diffed instead of destroyed/recreated on every update.
   - For `StyledSwitch` bound to external state, handle user toggles in `onToggled` and pair with
     a `Binding { target: mySwitch; property: "checked"; value: ... }` so imperative clicks do not
     permanently break the declarative binding.
9. **`StyledToolTip` inside non-hoverable items**:
   - `StyledToolTip` checks `parent.hovered === undefined || parent?.hovered`. Placing it inside a
     `MaterialSymbol`, `Text`, or `Rectangle` (which lack `.hovered`) makes the tooltip stay
     **permanently visible** even when its parent has `visible: false`. Either attach it to a
     hoverable `Control` (`Button`/`RippleButton`) or pass `extraVisibleCondition: false` +
     `alternativeVisibleCondition: myMouseArea.containsMouse`.
10. **Interactive hover popups (`LazyLoader`, `HoverHandler`, and bridge gap)**:
    - A `LazyLoader` root element does not instantiate sibling non-visual children like `Timer`;
      wrap `Timer` + `LazyLoader` inside a root `Item`.
    - Use `HoverHandler` (not `MouseArea`) on a popup container with clickable children: a
      `MouseArea` beneath `RippleButton`s fires `onExited` as soon as the pointer moves onto a
      child button. Also include the bar-adjacent `elevationMargin` strip inside `mask: Region`
      (`hoverBridge`) so moving slowly from the bar into the popup never crosses a dead zone.
11. **FBO / EGL exhaustion with many windows**:
    - Every `RippleButton` sets `layer.enabled: true` + `OpacityMask` (allocating an offscreen GPU
      FBO). In high-cardinality window lists or multi-window switcher pills (`ActiveWindow.qml`,
      `OverviewWidget.qml`, `WorkspaceWindowsPopup.qml`), prefer lightweight `Rectangle` +
      `MouseArea` + `Behavior on color`, cap pill icons with a `+N` overflow badge, virtualize
      popups with a height-capped `ListView`, and guard `ScreencopyView` / `OpacityMask` against
      tiny `<= 2px` squeezed windows (`OverviewWindow.qml`).
12. **No-warp window focus from UI clicks**:
    - `Hyprland.dispatch` accepts a Lua function directly (`function() ... end`). Use
      `HyprlandData.focusWindowNoWarp(address)` to atomically toggle `cursor:no_warps = true`
      around `hl.dsp.focus(...)` and restore the user's setting so clicking bar/overview chips
      does not warp the cursor to the window center.
13. **`ScriptModel` + `DelegateChooser` on plain JS objects**:
    - `ScriptModel { objectProp: "..." }` with plain JS dicts reuses existing `Repeater` slots
      in-place via `dataChanged`, and Qt's `DelegateChooser` does **not** swap the instantiated
      `DelegateChoice` component on `dataChanged` — leaving the old visual component bound to
      the new slot's `modelData`. Use plain JS arrays directly as `Repeater.model` whenever a
      `DelegateChooser` switches component types dynamically (e.g., `AndroidQuickPanel.qml`).
