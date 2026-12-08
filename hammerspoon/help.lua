-- Hyper key cheat sheet popup (bound to Hyper+H) with smart ESC dismissal

---@diagnostic disable-next-line: undefined-global
local hs = hs

local M = {}

local state = { isVisible = false, uuid = nil }

local escapeTap = hs.eventtap.new({ hs.eventtap.event.types.keyDown }, function(event)
  if event:getKeyCode() == 53 then -- Hardware keycode for ESC
    M.close()
    return true                    -- Consume ESC so it doesn't leak to the OS
  end
  return false
end)
M.escapeTap = escapeTap

function M.close()
  if not state.isVisible then return false end
  if state.uuid then
    hs.alert.closeSpecific(state.uuid)
  end
  state.isVisible = false
  state.uuid = nil
  escapeTap:stop()
  return true
end

function M.setup(opts)
  local mnemonicWidth = 12
  for _, item in ipairs(opts.appShortcuts) do
    if #item.mnemonic > mnemonicWidth then
      mnemonicWidth = #item.mnemonic
    end
  end
  local rowFormat = "%-" .. mnemonicWidth .. "s →  %s"

  local helpText = "🚀 App Shortcuts (" .. opts.activeProfile .. ")\n" ..
      "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n"

  for _, item in ipairs(opts.appShortcuts) do
    helpText = helpText .. string.format(rowFormat .. "\n", item.mnemonic, item.app)
  end

  helpText = helpText .. "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n"
  helpText = helpText .. string.format(rowFormat .. "\n", "[A]I", "Gemini Mini Chat")
  helpText = helpText .. string.format(rowFormat .. "\n", "[D]own", "Homerow Scroll")
  helpText = helpText .. string.format(rowFormat .. "\n", "[F]ind", "Homerow Find")
  helpText = helpText .. string.format(rowFormat .. "\n", "[I]nsert", "Insert Mode")
  helpText = helpText .. string.format(rowFormat, "[W]indow", "Window Mode")

  local function toggle()
    if state.isVisible then
      M.close()
    else
      hs.alert.closeAll()
      state.uuid = hs.alert.show(helpText, 999999)
      state.isVisible = true
      escapeTap:start()
    end
  end

  opts.hyperBindings["h"] = toggle
  M.hotkey = hs.hotkey.bind(opts.hyper, "h", toggle)
  return M
end

return M
