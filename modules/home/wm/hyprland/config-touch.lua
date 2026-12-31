-- Touchscreen gestures and tablet-mode keybindings (loaded only with hyprgrass).

hl.config({
	gestures = {
		workspace_swipe_touch = true,
		workspace_swipe_cancel_ratio = 0.15,
	},
})

-- Manual virtual keyboard toggle (also mapped to a three-finger tap below).
hl.bind("SUPER + SHIFT + O", hl.dsp.exec_cmd("osk-toggle"))

-- hyprgrass registers its Lua API when the plugin finishes loading, which can
-- happen after the first config pass. Re-running this file on the config reload
-- triggered by the plugin load then installs the touch bindings below.
if hl.plugin.hyprgrass then
	hl.config({
		plugin = {
			hyprgrass = {
				sensitivity = 3.5,
				long_press_delay = 400,
				resize_on_border_long_press = true,
				edge_margin = 10,
				hold_touches = true,
				hold_touches_delay = 40,
			},
		},
	})

	-- Three-finger horizontal swipe switches workspaces.
	hl.plugin.hyprgrass.gesture({
		pattern = { kind = "swipe", fingers = 3, direction = "horizontal" },
		action = "workspace",
	})

	-- Three-finger swipe up opens the Noctalia launcher.
	hl.plugin.hyprgrass.bind({
		pattern = { kind = "swipe", fingers = 3, direction = "up" },
		action = hl.dsp.exec_cmd("noctalia msg panel-toggle launcher"),
	})

	-- Three-finger swipe down opens the Noctalia control center.
	hl.plugin.hyprgrass.bind({
		pattern = { kind = "swipe", fingers = 3, direction = "down" },
		action = hl.dsp.exec_cmd("noctalia msg panel-toggle control-center"),
	})

	-- Three-finger tap toggles the virtual keyboard.
	hl.plugin.hyprgrass.bind({
		pattern = { kind = "tap", fingers = 3 },
		action = hl.dsp.exec_cmd("osk-toggle"),
	})

	-- Four-finger swipe down closes the focused window.
	hl.plugin.hyprgrass.bind({
		pattern = { kind = "swipe", fingers = 4, direction = "down" },
		action = hl.dsp.window.close(),
	})
end
