-- Keyboard remapping: Ctrl+; -> Escape & Tab -> Hyper key

---@diagnostic disable-next-line: undefined-global
local hs = hs

local M = {}

local eventtap   = hs.eventtap
local eventTypes = eventtap.event.types
local keyCodes   = hs.keycodes.map

local TAB_CODE       = keyCodes["tab"] or 48
local SEMICOLON_CODE = keyCodes["semicolon"] or keyCodes[";"] or 41
local ESCAPE_CODE    = keyCodes["escape"] or 53
local SYNTHETIC_TAG  = 0x48534859 -- Marker in eventSourceUserData for our synthetic keystrokes
local USER_DATA_PROP = eventtap.event.properties.eventSourceUserData

local function hasAnyMainModifier(flags)
  return flags.cmd or flags.alt or flags.ctrl or flags.shift
end

local function postSyntheticKeyStroke(mods, key)
  local down = eventtap.event.newKeyEvent(mods, key, true)
  down:setProperty(USER_DATA_PROP, SYNTHETIC_TAG)
  local up = eventtap.event.newKeyEvent(mods, key, false)
  up:setProperty(USER_DATA_PROP, SYNTHETIC_TAG)
  down:post()
  up:post()
end

function M.setup(opts)
  local hyper          = opts.hyper
  local hyperBindings  = opts.hyperBindings
  local escapeHandlers = opts.escapeHandlers or {}

  local tabHeldAsHyper    = false
  local tabUsedWithKey    = false
  local suppressNextTabUp = false
  local chordedKeys       = {}

  -- -------------------------------------------------------------------
  -- Rule 1: Ctrl + Semicolon -> Escape
  -- Bound as a Carbon hotkey (RegisterEventHotKey) so WindowServer routes
  -- it BEFORE app session event taps like Homerow can swallow it.
  -- -------------------------------------------------------------------
  local function sendEscape()
    if tabHeldAsHyper then return end
    for _, handler in ipairs(escapeHandlers) do
      if handler() then return end
    end
    postSyntheticKeyStroke({}, ESCAPE_CODE)
  end

  if M.ctrlSemicolonHotkey then M.ctrlSemicolonHotkey:delete() end
  M.ctrlSemicolonHotkey = hs.hotkey.bind({ "ctrl" }, SEMICOLON_CODE, sendEscape, nil, sendEscape)

  -- -------------------------------------------------------------------
  -- Rule 2: Tab -> Hyper Key (only if NO modifier was held when Tab pressed)
  -- -------------------------------------------------------------------
  if M.keyboardTap then M.keyboardTap:stop() end
  M.keyboardTap = eventtap.new({ eventTypes.keyDown, eventTypes.keyUp }, function(event)
    if event:getProperty(USER_DATA_PROP) == SYNTHETIC_TAG then
      return false
    end

    local keyCode   = event:getKeyCode()
    local flags     = event:getFlags()
    local isKeyDown = (event:getType() == eventTypes.keyDown)
    local isRepeat  = (event:getProperty(eventtap.event.properties.keyboardEventAutorepeat) == 1)

    if keyCode == TAB_CODE then
      if isKeyDown then
        -- Ignore Tab auto-repeats while waiting for release after an external Hyper broadcast
        if isRepeat and suppressNextTabUp then
          return true
        end
        suppressNextTabUp = false

        -- If Cmd, Ctrl, Opt, or Shift is already held (e.g. Cmd+Tab, Ctrl+Tab, Shift+Tab),
        -- pass Tab through normally
        if not tabHeldAsHyper and hasAnyMainModifier(flags) then
          return false
        end

        if not tabHeldAsHyper then
          tabHeldAsHyper = true
          tabUsedWithKey = false
          chordedKeys    = {}
        end
        return true -- Swallow raw Tab keyDown
      else
        if suppressNextTabUp then
          suppressNextTabUp = false
          return true
        end
        if tabHeldAsHyper then
          local sendPlainTab = not tabUsedWithKey
          tabHeldAsHyper = false
          tabUsedWithKey = false

          -- Fire Tab on release if no key was chorded
          if sendPlainTab then
            postSyntheticKeyStroke({}, TAB_CODE)
          end
          return true
        end
        return false
      end
    end

    -- Chording a key while Tab is held as Hyper
    if tabHeldAsHyper then
      if isKeyDown then
        -- Ignore auto-repeats of keys that were already held down before Tab was pressed
        if isRepeat and not chordedKeys[keyCode] then
          return false
        end

        tabUsedWithKey = true
        chordedKeys[keyCode] = true
        local keyName = keyCodes[keyCode]

        if not isRepeat and keyName then
          local lowerKey = string.lower(keyName)

          -- 1) If bound inside Hammerspoon (App Launcher, Window/Insert modal, Help), call directly
          if hyperBindings[lowerKey] then
            hyperBindings[lowerKey]()
            return true
          end

          -- 2) Otherwise broadcast synthetic Hyper + Key for external apps (Homerow D/F, Gemini A, etc.).
          -- Disarm Hyper immediately so an app that grabs keyboard focus/eventtap (like Homerow)
          -- swallowing the subsequent Tab keyUp cannot leave Hyper stuck on.
          tabHeldAsHyper = false
          tabUsedWithKey = false
          suppressNextTabUp = true
          postSyntheticKeyStroke(hyper, keyCode)
          return true
        end

        return true
      else
        -- On keyUp: only swallow if this key was actually chorded AFTER Tab was pressed.
        -- If the key was pressed before Tab (fast typing rollover like "s" -> "Tab"),
        -- let its keyUp pass through without cancelling plain Tab!
        if chordedKeys[keyCode] then
          chordedKeys[keyCode] = nil
          return true
        end
        return false
      end
    end

    -- Swallow trailing auto-repeats and keyUp of a chorded key after Tab/Hyper disarms
    if chordedKeys[keyCode] then
      if not isKeyDown then
        chordedKeys[keyCode] = nil
        return true
      elseif isRepeat then
        return true
      else
        -- Fresh non-repeat keyDown means the previous keyUp was swallowed externally
        chordedKeys[keyCode] = nil
      end
    end

    return false
  end)

  M.keyboardTap:start()

  -- Keep eventtap alive if macOS ever disables it due to timeout
  if M.tapWatchdog then M.tapWatchdog:stop() end
  M.tapWatchdog = hs.timer.doEvery(5, function()
    if M.keyboardTap and not M.keyboardTap:isEnabled() then
      M.keyboardTap:start()
    end
  end)

  return M
end

return M
