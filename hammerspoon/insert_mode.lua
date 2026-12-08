-- Insert mode modal for date/time snippets (bound to Hyper+I)

---@diagnostic disable-next-line: undefined-global
local hs = hs

local M = {}

local actions = {
  { key = "D", desc = "Current Date (YYYY-MM-DD)",            format = "%Y-%m-%d" },
  { key = "T", desc = "Current Time (HH:MM)",                 format = "%H:%M" },
  { key = "N", desc = "Current Date Time (YYYY-MM-DD HH:MM)", format = "%Y-%m-%d %H:%M" },
}

local function buildHelpText()
  local text = "📝 Insert Mode\n━━━━━━━━━━━━━━\n"
  for _, action in ipairs(actions) do
    text = text .. action.key .. "  →  " .. action.desc .. "\n"
  end
  return text .. "Esc → Cancel"
end

function M.setup(opts)
  local modal = hs.hotkey.modal.new(opts.hyper, "I")
  local active = false
  local helpText = buildHelpText()

  function modal:entered()
    active = true
    opts.closeHelp()
    hs.alert.closeAll()
    hs.alert.show(helpText, 999999)
  end

  function modal:exited()
    active = false
    hs.alert.closeAll()
  end

  opts.hyperBindings["i"] = function()
    if active then modal:exit() else modal:enter() end
  end

  for _, action in ipairs(actions) do
    modal:bind("", string.lower(action.key), function()
      modal:exit()
      hs.eventtap.keyStrokes(os.date(action.format))
    end)
  end

  modal:bind("", "escape", function()
    modal:exit()
  end)

  M.modal = modal
  M.exitIfActive = function()
    if not active then return false end
    modal:exit()
    return true
  end

  return M
end

return M
