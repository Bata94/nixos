-- Keep the on-screen keyboard above and interactive on the session lock screen.
hl.layer_rule({
	name = "wvkbd-above-lock",
	match = { namespace = "^wvkbd$" },
	above_lock = 2,
})
