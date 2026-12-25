-- This file will not be overwritten across dots-hyprland updates.
-- The file name is for the sake of organization and does not matter
-- See the corresponding files in ~/.config/hypr/hyprland for examples

-- App drawer (GNOME-style app menu) backdrop blur
hl.layer_rule({ match = { namespace = "quickshell:appDrawer" }, blur = true })
hl.layer_rule({ match = { namespace = "quickshell:appDrawer" }, no_anim = true })
hl.layer_rule({ match = { namespace = "quickshell:appDrawer" }, ignore_alpha = 0 })
