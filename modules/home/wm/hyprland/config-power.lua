-- Lock/blank on a short power-key press, and wake outputs when they are off.
hl.bind("XF86PowerOff", hl.dsp.exec_cmd("hypr-power-key"), { locked = true })
