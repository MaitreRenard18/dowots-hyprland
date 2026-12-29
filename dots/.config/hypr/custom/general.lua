-- This file will not be overwritten across dots-hyprland updates.
-- The file name is for the sake of organization and does not matter
-- See the corresponding files in ~/.config/hypr/hyprland for examples

hl.config({
    input = {
        kb_layout = "fr",
    },
    misc = {
        on_focus_under_fullscreen = 1,
    },
    render = {
        cm_auto_hdr = 0,
        direct_scanout = 2,
    },
})

hl.device({
    name = "corsair-harpoon",
    accel_profile = "flat",
})

-- Unset default 3-finger swipe-to-move (3-finger vertical volume handled continuously by touchpad_volume_gesture.py)
hl.gesture({
    fingers = 3,
    direction = "swipe",
    action = "unset",
})

