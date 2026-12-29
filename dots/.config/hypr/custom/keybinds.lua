-- This file will not be overwritten across dots-hyprland updates.
-- The file name is for the sake of organization and does not matter
-- See the corresponding files in ~/.config/hypr/hyprland for examples

-- Move active window to workspace with SUPER + SHIFT + [1-9, 0] (top row keycodes for AZERTY + numpad)
local numberkey = { 10, 11, 12, 13, 14, 15, 16, 17, 18, 19 }
local numpadkey = { 87, 88, 89, 83, 84, 85, 79, 80, 81, 90 }

for i = 1, 10 do
    hl.bind("SUPER + SHIFT + code:" .. numberkey[i], function()
        hl.dispatch(hl.dsp.window.move({ workspace = workspace_in_group(i) }))
    end, { description = "Window: Move to workspace " .. i })

    hl.bind("SUPER + SHIFT + code:" .. numpadkey[i], function()
        hl.dispatch(hl.dsp.window.move({ workspace = workspace_in_group(i) }))
    end)
end

-- Cycle focus between windows with ALT + Tab / ALT + SHIFT + Tab
hl.bind("ALT + Tab", function()
    hl.dispatch(hl.dsp.window.cycle_next())
    hl.dispatch(hl.dsp.window.alter_zorder({ mode = "top" }))
end, { description = "Window: Focus next" })

hl.bind("ALT + SHIFT + Tab", function()
    hl.dispatch(hl.dsp.window.cycle_next({ next = false }))
    hl.dispatch(hl.dsp.window.alter_zorder({ mode = "top" }))
end, { description = "Window: Focus previous" })

-- 3-finger tap on touchpad (BTN_MIDDLE / mouse:274) -> toggle media play/pause
-- Scoped strictly to the touchpad so regular mouse middle-click stays untouched
hl.bind("mouse:274", hl.dsp.exec_cmd("playerctl play-pause"), {
    locked = true,
    device = { inclusive = true, list = { "elan1200:00-04f3:30f7-touchpad" } },
    description = "Media: Play/pause (3-finger tap)",
})

