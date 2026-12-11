--################
--## AUTOSTART ###
--################

hl.on("hyprland.start", function()
	hl.exec_cmd(
		"dbus-update-activation-environment DISPLAY I3SOCK SWAYSOCK WAYLAND_DISPLAY XDG_CURRENT_DESKTOP=Hyprland"
	)
	hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP")
	hl.exec_cmd("systemctl --user import-environment WAYLAND_DISPLAY XDG_CURRENT_DESKTOP")
	hl.exec_cmd("systemctl --user restart xdg-desktop-portal.service")
	hl.exec_cmd("sleep 1 && /usr/lib/xdg-desktop-portal-hyprland &")
	hl.exec_cmd("systemctl --user start hyprpolkitagent")

	hl.exec_cmd("wayle shell") -- top bar, notifications, OSD (config: ~/.config/wayle)
	hl.exec_cmd("awww-daemon") -- wallpaper (animated gif support)
	hl.exec_cmd("kdeconnectd")
end)

hl.on("config.reloaded", function()
	hl.exec_cmd("awww img ~/.config/hypr/Wallpapers/violet-descent.gif")
	-- GTK3 apps need adw-gtk-theme for the dark theme to apply
	hl.exec_cmd('gsettings set org.gnome.desktop.interface color-scheme "prefer-dark"')
	hl.exec_cmd('gsettings set org.gnome.desktop.interface gtk-theme "adw-gtk3"')
end)
