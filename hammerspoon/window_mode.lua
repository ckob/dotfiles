-- Window management modal (bound to Hyper+W)

---@diagnostic disable-next-line: undefined-global
local hs = hs

local M = {}

local actions = {
  { key = "H", desc = "Left Half",    dir = "left" },
  { key = "L", desc = "Right Half",   dir = "right" },
  { key = "K", desc = "Top Half",     dir = "top" },
  { key = "J", desc = "Bottom Half",  dir = "bottom" },
  { key = "M", desc = "Maximize",     dir = "maximize" },
  { key = "C", desc = "Center (60%)", dir = "center" },
}

local function buildHelpText()
  local text = "🪟 Window Mode\n━━━━━━━━━━━━━━\n"
  for _, action in ipairs(actions) do
    text = text .. action.key .. "  →  " .. action.desc .. "\n"
  end
  return text .. "Esc → Cancel"
end

local function moveWindow(direction)
  local win = hs.window.focusedWindow()
  if not win then return end

  local f = win:frame()
  local screen = win:screen():frame()

  if direction == "left" then
    f.x = screen.x
    f.y = screen.y
    f.w = screen.w / 2
    f.h = screen.h
  elseif direction == "right" then
    f.x = screen.x + (screen.w / 2)
    f.y = screen.y
    f.w = screen.w / 2
    f.h = screen.h
  elseif direction == "top" then
    f.x = screen.x
    f.y = screen.y
    f.w = screen.w
    f.h = screen.h / 2
  elseif direction == "bottom" then
    f.x = screen.x
    f.y = screen.y + (screen.h / 2)
    f.w = screen.w
    f.h = screen.h / 2
  elseif direction == "maximize" then
    f = screen
  elseif direction == "center" then
    local wRatio = 0.60
    f.w = screen.w * wRatio
    f.h = screen.h
    f.x = screen.x + (screen.w - f.w) / 2
    f.y = screen.y
  end

  win:setFrame(f)
end

function M.setup(opts)
  local modal = hs.hotkey.modal.new(opts.hyper, "W")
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

  opts.hyperBindings["w"] = function()
    if active then modal:exit() else modal:enter() end
  end

  for _, action in ipairs(actions) do
    modal:bind("", string.lower(action.key), function()
      moveWindow(action.dir)
      modal:exit()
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
