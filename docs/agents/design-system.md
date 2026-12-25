# Material Design 3 Expressive System

The `ii` shell follows **Material Design 3 Expressive**, centralized in the
[Appearance.qml](../../dots/.config/quickshell/ii/modules/common/Appearance.qml) singleton.
Base palette tokens (`m3colors`) are generated dynamically from the wallpaper by **Matugen**
and loaded via `MaterialThemeLoader`.

## Color System: `m3colors` vs `colors.colLayer*`

Never hardcode hex colors inside components: always use `Appearance.colors.*` or
`Appearance.m3colors.*`.

### ⚠️ Critical Trap: Transparency of `colLayer1..4`

In [Appearance.qml](../../dots/.config/quickshell/ii/modules/common/Appearance.qml), two
transparency levels exist side by side:

- `backgroundTransparency`: controls the primary backdrop of panels (`colLayer0`,
  `colBackgroundSurfaceContainer`). Equals `0` when `Config.options.appearance.transparency.enable`
  is `false`, and `0.11–0.22` (or `autoBackgroundTransparency` derived by `ColorQuantizer`
  from the wallpaper) when enabled.
- `contentTransparency`: defaults to **`0.9` in automatic mode** (`autoContentTransparency`).
  Tokens `colLayer1`, `colLayer2`, `colLayer3`, `colLayer4` are resolved via
  `ColorUtils.solveOverlayColor(..., 1 - contentTransparency)` → their **alpha is ~0.10**.

**Practical rules:**
- `colLayer0`: primary background for fullscreen or floating panels (Bar, Sidebars, Cheatsheet,
  WallpaperSelector, **AppDrawer**). Automatically respects the *Transparency* setting.
- `colBackgroundSurfaceContainer`: translucent container surface that also follows
  `backgroundTransparency` (used for the `SearchWidget` and `AppDrawer` search bars).
- `colLayer1..4`: only for **nested sub-surfaces inside** a panel already backed by `colLayer0`.
- **Floating context menus / popups over icons**: **never** use `colLayer2` (90% transparent,
  making text unreadable over app icons underneath). Use opaque M3 tokens:
  - Background: `Appearance.m3colors.m3surfaceContainerHigh`
  - Item hover: `Appearance.m3colors.m3surfaceContainerHighest`
  - Ripple: `Appearance.colors.colSurfaceContainerHighestActive`
  - Text / icons: `Appearance.m3colors.m3onSurface`

### Transparency & Hyprland Blur

Background blur is rendered by Hyprland (`hl.layer_rule` with `blur = true`), not by Qt.
The user's **Transparency** toggle (`Config.options.appearance.transparency.enable`, in the
*Quick* settings tab) controls whether that blur shows through:

- **Enabled (`true`)** → `Appearance.colors.colLayer0` is translucent → Hyprland blur shows
  through behind the panel.
- **Disabled (`false`)** → `Appearance.backgroundTransparency` becomes `0` → `colLayer0` is
  100% opaque → **no blur visible at all**.

⚠️ **Never** bypass `colLayer0` with a hardcoded `ColorUtils.transparentize(m3background, 0.14)`
on a fullscreen `PanelWindow`: blur would stay active even when the user disables Transparency
in Settings. (Previously hit in `AppDrawer.qml`, fixed by using `color: Appearance.colors.colLayer0`.)

## Rounding, Typography & Animation Tokens

- **Rounding** (`Appearance.rounding.*`): `unsharpen` (2), `unsharpenmore` (6), `verysmall` (8),
  `small` (12), `normal` (17), `large` (23), `verylarge` (30), `full` (9999),
  `windowRounding` (18), `screenRounding` (23).
- **Typography** (`Appearance.font.*`):
  - Families: `main` / `numbers` / `title` (`Google Sans Flex`), `expressive` (`Space Grotesk`),
    `monospace` / `iconNerd` (`JetBrains Mono NF`), `iconMaterial` (`Material Symbols Rounded`).
  - Sizes: `smallest` (10), `smaller` (12), `smallie` (13), `small` (15), `normal` (16),
    `large` (17), `larger` (19), `huge` (22), `title` (22).
- **Animations** (`Appearance.animation.*`): ready-to-use M3 Expressive Bézier curves via
  `.createObject(this)` inside a `Behavior`:
  - `elementMove` (500 ms, standard spatial)
  - `elementMoveSmall` (350 ms, fast spatial — ideal for icon scaling, pagination dots)
  - `elementMoveEnter` (400 ms, emphasized decel — panel entrances)
  - `elementMoveExit` (200 ms)
  - `elementMoveFast` (200 ms, effects/colors/opacity)

## UI Primitives (`modules/common/widgets/`)

| Component | Usage & conventions |
| --------- | ------------------- |
| `RippleButton` | Material button with ripple, `toggled`, `buttonRadius`, `colBackground*`, `altAction` (right-click), `middleClickAction` |
| `IconToolbarButton` | Circular Material icon button for toolbars / search bars (`text: "apps"`, `toggled`) |
| `ToolbarTextField` | Rounded text field; **set `colBackground: "transparent"`** when placed inside a pill container (`colBackgroundSurfaceContainer`) to avoid nested pills |
| `MaterialShapeWrappedMaterialSymbol` | MD3 shape badge ("macaron", e.g., `Cookie7Sided` + `"search"`, `Clover4Leaf` + `"apps"`), `colSecondaryContainer` fill with `colOnSecondaryContainer` symbol |
| `MaterialSymbol` | Material Symbols Rounded glyph (`text`, `iconSize`, `fill: 0 \| 1`, `color`, `animateChange`) |
| `StyledText` | Text styled with `Appearance.font.family.main` and variable font axes |
| `StyledToolTip` | Tooltip attached as a child of a button (`text: Translation.tr(...)`) |
| `PagePlaceholder` | Centered empty state with `MaterialShapeWrappedMaterialSymbol`, title, and description (used for empty search results) |
| `StyledRectangularShadow` | Drop shadow for floating surfaces (⚠️ **omit** on search bars, see preferences below) |
| `StyledFlickable` / `StyledScrollBar` | Smooth scrolling tuned for mouse + touchpad |

## Established User Visual Preferences

These choices come from direct screenshot feedback and should guide future UI work:

1. **Unified search bars (AppDrawer & Overview)**:
   - Pill container using `Appearance.colors.colBackgroundSurfaceContainer`, **no `StyledRectangularShadow`**
     and **no border**.
   - MD3 `MaterialShapeWrappedMaterialSymbol` badge on the left (`Cookie7Sided` + `"search"` at
     rest, morphing to `Clover4Leaf` + `"apps"` while typing in AppDrawer).
   - `ToolbarTextField` with **`colBackground: "transparent"`** so the text field blends into
     the bar with zero nested pills.
2. **Context menus**:
   - **Opaque** background (`Appearance.m3colors.m3surfaceContainerHigh`), **no border**.
   - Keep `StyledRectangularShadow` to lift the menu cleanly above the grid underneath.
3. **App grid (`AppDrawer`)**:
   - Fullscreen GNOME-style layout, grid and side chevrons **strictly centered** horizontally,
     pill category chips above, expanding pagination dots below.
