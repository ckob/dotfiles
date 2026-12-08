-- Hardware key remapping via hidutil (self-contained & self-healing)
-- Maps:
--   1. Caps Lock (0x700000039)        -> Left Control (0x7000000E0)
--   2. Non-US Backslash (0x700000064) -> Grave Accent / Tilde (0x700000035)

---@diagnostic disable-next-line: undefined-global
local hs = hs

local M = {}

local hidutilMapping = [[{"UserKeyMapping":[
  {"HIDKeyboardModifierMappingSrc":0x700000039,"HIDKeyboardModifierMappingDst":0x7000000E0},
  {"HIDKeyboardModifierMappingSrc":0x700000064,"HIDKeyboardModifierMappingDst":0x700000035}
]}]]

local function apply()
  local cleanJson = hidutilMapping:gsub("%s+", "")
  hs.task.new("/usr/bin/hidutil", nil, { "property", "--set", cleanJson }):start()
end

function M.start()
  apply()

  if M.sleepWatcher then M.sleepWatcher:stop() end
  M.sleepWatcher = hs.caffeinate.watcher.new(function(eventType)
    if eventType == hs.caffeinate.watcher.systemDidWake or
       eventType == hs.caffeinate.watcher.screensDidUnlock then
      hs.timer.doAfter(1, apply)
    end
  end):start()

  if M.usbWatcher then M.usbWatcher:stop() end
  M.usbWatcher = hs.usb.watcher.new(function(data)
    if data.eventType == "added" then
      hs.timer.doAfter(1, apply)
    end
  end):start()
end

return M
