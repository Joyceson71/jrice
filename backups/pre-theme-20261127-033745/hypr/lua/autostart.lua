-- ==========================================
-- J-RICE STARTUP APPLICATIONS
-- ==========================================

hl.on("hyprland.start", function()
    hl.exec_cmd("waybar")
    hl.exec_cmd("nm-applet --indicator")
    hl.exec_cmd("swaybg -c '#10121f'")
end)
