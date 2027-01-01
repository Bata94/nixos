--!nonstrict

local runtimeDir = noctalia.getenv("XDG_RUNTIME_DIR") or ""
local enabledPath = runtimeDir .. "/hypr-eyecandy-enabled"
local modePath = runtimeDir .. "/hypr-eyecandy-mode"

local enabled = true
local mode = "auto"
local busy = false
local available = noctalia.commandExists("hypr-eyecandy")
local lastPublished = nil

local function readTrimmed(path)
  if runtimeDir == "" then
    return ""
  end
  local contents = noctalia.readFile(path)
  if contents == nil then
    return ""
  end
  return noctalia.string.trim(contents)
end

local function publish()
  local state = {
    enabled = enabled,
    mode = mode,
    busy = busy,
    available = available,
  }
  if
    lastPublished ~= nil
    and lastPublished.enabled == state.enabled
    and lastPublished.mode == state.mode
    and lastPublished.busy == state.busy
    and lastPublished.available == state.available
  then
    return
  end
  lastPublished = state
  noctalia.state.set("eyecandy_state", state)
end

local function refresh()
  local rawEnabled = readTrimmed(enabledPath)
  if rawEnabled ~= "" then
    enabled = rawEnabled == "true"
  end
  local rawMode = readTrimmed(modePath)
  mode = (rawMode == "on" or rawMode == "off") and rawMode or "auto"
  publish()
end

local function run(action)
  if busy or not available then
    return
  end
  busy = true
  publish()
  noctalia.runAsync({"hypr-eyecandy", action}, function(result)
    busy = false
    if result.exitCode ~= 0 then
      noctalia.log("hypr-eyecandy " .. action .. " failed: " .. noctalia.string.trim(result.stderr or ""))
    end
    refresh()
  end)
end

noctalia.state.watch("eyecandy_command", function(command)
  if type(command) ~= "table" then
    return
  end
  if command.action == "toggle" then
    run("toggle")
  elseif command.action == "auto" then
    run("auto")
  elseif command.action == "refresh" then
    refresh()
  end
end)

noctalia.setUpdateInterval(1000)

function update()
  if not busy then
    refresh()
  end
end

refresh()
