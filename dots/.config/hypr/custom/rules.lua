-- This file will not be overwritten across dots-hyprland updates.
-- The file name is for the sake of organization and does not matter
-- See the corresponding files in ~/.config/hypr/hyprland for examples

-- App drawer floating panel (matching overview: no backdrop blur or slide anim)
hl.layer_rule({ match = { namespace = "quickshell:appDrawer" }, no_anim = true })
