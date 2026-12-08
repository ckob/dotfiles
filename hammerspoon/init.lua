-- =====================================================================
-- HAMMERSPOON ENTRYPOINT
-- =====================================================================

---@diagnostic disable-next-line: undefined-global
local hs = hs

local hyper = { "ctrl", "alt", "cmd", "shift" }

-- Global UI settings
hs.window.animationDuration        = 0
hs.alert.defaultStyle.strokeColor  = { white = 1, alpha = 0 }
hs.alert.defaultStyle.fillColor    = { white = 0.1, alpha = 0.95 }
hs.alert.defaultStyle.textColor    = { white = 1, alpha = 1 }
hs.alert.defaultStyle.strokeWidth  = 0
hs.alert.defaultStyle.radius       = 16
hs.alert.defaultStyle.textSize     = 18
hs.alert.defaultStyle.textFont     = "Menlo"
hs.alert.defaultStyle.atScreenEdge = 0

-- Profile detection
-- Optional manual override from HS console:
--   hs.settings.set("profile", "personal"); hs.reload()
--   hs.settings.clear("profile"); hs.reload()
local function detectProfile()
  local override = hs.settings.get("profile")
  if type(override) == "string" and override ~= "" then
    return override
  end
  return (os.getenv("USER") == "charly") and "personal" or "work"
end

local activeProfile = detectProfile()
local ok, profileConfig = pcall(require, "profiles." .. activeProfile)
if not ok or type(profileConfig) ~= "table" then
  hs.printf("Failed to load Hammerspoon profile '%s': %s", activeProfile, tostring(profileConfig))
  profileConfig = {}
end

-- Shared internal Hyper action registry
local hyperBindings = {}

-- Load & wire feature modules
require("hidutil").start()

local help = require("help")
local appShortcuts = require("apps").setup({
  hyper         = hyper,
  hyperBindings = hyperBindings,
  profileConfig = profileConfig,
  closeHelp     = help.close,
})

local windowMode = require("window_mode").setup({
  hyper         = hyper,
  hyperBindings = hyperBindings,
  closeHelp     = help.close,
})

local insertMode = require("insert_mode").setup({
  hyper         = hyper,
  hyperBindings = hyperBindings,
  closeHelp     = help.close,
})

help.setup({
  hyper         = hyper,
  hyperBindings = hyperBindings,
  activeProfile = activeProfile,
  appShortcuts  = appShortcuts,
})

require("keyboard").setup({
  hyper          = hyper,
  hyperBindings  = hyperBindings,
  escapeHandlers = {
    help.close,
    windowMode.exitIfActive,
    insertMode.exitIfActive,
  },
})

require("homerow").start()

-- Auto-reload on any .lua change in config directory
local function reloadConfig(files)
  for _, file in pairs(files) do
    if file:sub(-4) == ".lua" then
      hs.reload()
      return
    end
  end
end

if _G.configWatcher then _G.configWatcher:stop() end
_G.configWatcher = hs.pathwatcher.new(hs.configdir .. "/", reloadConfig):start()

hs.alert.show("Hammerspoon Config Loaded (" .. activeProfile .. ")", 1)
