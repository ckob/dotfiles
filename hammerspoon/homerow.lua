-- Auto-dismisses Homerow's "Homerow Pro" upsell popup and restores focus.

---@diagnostic disable-next-line: undefined-global
local hs = hs

local M = {}

local BUNDLE_ID = "com.superultra.Homerow"
local lastApp = nil
local homerowActivatedAt = 0
local lastDismissedAt = 0

do
  local front = hs.application.frontmostApplication()
  if front and front:bundleID() ~= BUNDLE_ID then lastApp = front end
end

local function findPopupButton(el, state, depth)
  if not el or depth > 6 then return end
  local desc = el:attributeValue("AXDescription")
  if desc == "Homerow Pro" then
    state.isPro = true
  elseif desc == "Maybe later" and el:attributeValue("AXRole") == "AXButton" then
    state.button = el
  end
  if state.isPro and state.button then return end

  for _, child in ipairs(el:attributeValue("AXChildren") or {}) do
    findPopupButton(child, state, depth + 1)
    if state.isPro and state.button then return end
  end
end

local function restoreFocus()
  local front = hs.application.frontmostApplication()
  if not front or front:bundleID() ~= BUNDLE_ID then return end

  local axApp = hs.axuielement.applicationElement(front)
  local hasSettings = false
  for _, win in ipairs(axApp and axApp:attributeValue("AXWindows") or {}) do
    if win:attributeValue("AXSubrole") == "AXStandardWindow" then
      hasSettings = true
      break
    end
  end

  local justActivated = (hs.timer.secondsSinceEpoch() - homerowActivatedAt) < 0.5
  if (justActivated or not hasSettings) and lastApp and lastApp:isRunning() then
    lastApp:activate()
  end
end

local function checkElement(el, allowRetry)
  if not el then return end
  local role = el:attributeValue("AXRole")
  if role == "AXApplication" then
    for _, win in ipairs(el:attributeValue("AXWindows") or {}) do
      checkElement(win, allowRetry)
    end
    return
  end
  if role ~= "AXWindow" then return end

  local state = {}
  findPopupButton(el, state, 0)
  if state.isPro and state.button then
    lastDismissedAt = hs.timer.secondsSinceEpoch()
    state.button:performAction("AXPress")
    restoreFocus()
  elseif allowRetry then
    hs.timer.doAfter(0.05, function() checkElement(el, false) end)
  end
end

local function stopObserver()
  if M.observer then
    M.observer:stop()
    M.observer = nil
  end
end

local function attachObserver(app)
  stopObserver()
  if not app then return end

  local axApp = hs.axuielement.applicationElement(app)
  local observer = axApp and hs.axuielement.observer.new(app:pid())
  if not observer then return end

  observer:callback(function(_, element, notif)
    checkElement(element, notif == "AXWindowCreated" or notif == "AXApplicationActivated")
  end)

  for _, notif in ipairs({ "AXWindowCreated", "AXFocusedWindowChanged", "AXMainWindowChanged", "AXApplicationActivated" }) do
    pcall(function() observer:addWatcher(axApp, notif) end)
  end

  observer:start()
  M.observer = observer
  checkElement(axApp, false)
end

function M.start()
  if M.appWatcher then M.appWatcher:stop() end
  M.appWatcher = hs.application.watcher.new(function(_, eventType, app)
    if not app then return end
    if app:bundleID() ~= BUNDLE_ID then
      if eventType == hs.application.watcher.activated or eventType == hs.application.watcher.deactivated then
        lastApp = app
      end
      return
    end

    if eventType == hs.application.watcher.activated then
      local now = hs.timer.secondsSinceEpoch()
      homerowActivatedAt = now
      if (now - lastDismissedAt) < 0.3 and lastApp and lastApp:isRunning() then
        lastApp:activate()
      end
    elseif eventType == hs.application.watcher.launched then
      attachObserver(app)
    elseif eventType == hs.application.watcher.terminated then
      stopObserver()
    end
  end):start()

  attachObserver(hs.application.applicationsForBundleID(BUNDLE_ID)[1])
  return M
end

return M
