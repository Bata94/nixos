--!nonstrict

local state = noctalia.state.get("eyecandy_state") or {
  enabled = true,
  mode = "auto",
  busy = false,
  available = true,
}
local requestId = 0

local function render()
  local enabled = state.enabled == true
  shortcut.setLabel(if enabled then "EyeCandy On" else "EyeCandy Off")
  shortcut.setIcon("wand", "wand-off")
  shortcut.setActive(enabled)
  shortcut.setEnabled(state.available ~= false and state.busy ~= true)
end

noctalia.state.watch("eyecandy_state", function(value)
  if type(value) == "table" then
    state = value
    render()
  end
end)

render()

local function send(action)
  if state.available == false or state.busy == true then
    return
  end
  requestId += 1
  noctalia.state.set("eyecandy_command", {
    action = action,
    requestId = `shortcut-{noctalia.nowMs()}-{requestId}`,
  })
end

function onClick()
  send("toggle")
end

function onRightClick()
  send("auto")
end
