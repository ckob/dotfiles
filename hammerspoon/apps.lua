-- Application launcher shortcuts with profile override merging

---@diagnostic disable-next-line: undefined-global
local hs = hs

local M = {}

local baseAppShortcuts = {
  { key = "B", mnemonic = "[B]rowser",    app = "Brave Browser" },
  { key = "C", mnemonic = "[C]alendar",   app = "Calendar" },
  { key = "E", mnemonic = "[E]ditor",     app = "Visual Studio Code" },
  { key = "G", mnemonic = "[G]emini",     app = "Gemini" },
  { key = "K", mnemonic = "[K]ubernetes", app = "Freelens" },
  { key = "M", mnemonic = "[M]ail",       app = "Gmail" },
  { key = "N", mnemonic = "[N]otes",      app = "Obsidian" },
  { key = "P", mnemonic = "[P]asswords",  app = "1Password" },
  { key = "R", mnemonic = "[R]ider",      app = "Rider" },
  { key = "S", mnemonic = "[S]potify",    app = "Spotify" },
  { key = "T", mnemonic = "[T]erminal",   app = "Rex" },
  { key = "V", mnemonic = "[V]ideo",      app = "Google Meet" },
  { key = "X", mnemonic = "[X]at",        app = "Google Chat" },
  { key = "Z", mnemonic = "[Z]ed",        app = "Zed" },
}

local function mergeAppShortcuts(defaults, overrides)
  local byKey = {}
  for _, item in ipairs(defaults) do
    local key = string.upper(item.key)
    byKey[key] = { key = key, mnemonic = item.mnemonic, app = item.app }
  end

  if type(overrides) == "table" then
    for rawKey, override in pairs(overrides) do
      local key = string.upper(rawKey)
      if override == false then
        byKey[key] = nil
      elseif type(override) == "string" then
        local existing = byKey[key]
        if existing then
          existing.app = override
        else
          byKey[key] = { key = key, mnemonic = "[" .. key .. "]", app = override }
        end
      elseif type(override) == "table" then
        local existing = byKey[key]
        byKey[key] = {
          key = key,
          mnemonic = override.mnemonic or (existing and existing.mnemonic) or ("[" .. key .. "]"),
          app = override.app or (existing and existing.app),
        }
      end
    end
  end

  local merged = {}
  for _, item in pairs(byKey) do
    if item.app then
      table.insert(merged, item)
    end
  end

  table.sort(merged, function(a, b) return a.key < b.key end)
  return merged
end

function M.setup(opts)
  local appShortcuts = mergeAppShortcuts(baseAppShortcuts, opts.profileConfig.appShortcuts)
  M.hotkeys = {}

  for _, item in ipairs(appShortcuts) do
    local fn = function()
      opts.closeHelp()

      local frontmostApp = hs.application.frontmostApplication()
      if frontmostApp and frontmostApp:name() == item.app then
        frontmostApp:hide()
      else
        hs.application.launchOrFocus(item.app)
      end
    end
    opts.hyperBindings[string.lower(item.key)] = fn
    table.insert(M.hotkeys, hs.hotkey.bind(opts.hyper, item.key, fn))
  end

  return appShortcuts
end

return M
