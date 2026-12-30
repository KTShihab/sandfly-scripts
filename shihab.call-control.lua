-- Call control, a SandFly script for Android. Version 1.3, beta.
--
-- On a call screen only:
--   Swipe down with one finger   answers a ringing call, and switches the speaker during a call.
--   Swipe up with one finger     declines a ringing call, and ends the call during a call.
--   Swipe down with two fingers  opens Add call, for a conference call.
--   Swipe up with two fingers    opens the dialpad, for "press 1, press 2" menus.
--
-- All four gestures are chosen in the settings of the script and bound with sf.bind, so nothing
-- is set up by hand. On anything that is not a call screen every one of them is handed straight
-- back to SandFly, so it does what it normally does.
--
-- Built on the pattern of "Calls and notifications" by Prajil K.
--
-- Author: Shihabudheen K.T

local manifest = {
  id = 'shihab.call-control',
  name = 'Call control (beta)',
  author = 'Shihabudheen K.T',
  version = '1.4',
  minApiVersion = 6,
  testedApiVersion = 6,
  description = 'Answers, declines and controls a phone call with one-finger swipes, without finding the buttons on the screen. A gesture acts only while a call screen is in front; anywhere else it does what it normally does, so nothing is taken away from other apps.\n\nFeatures:\n- One-finger swipe down answers a ringing call, and switches the speaker during a call\n- One-finger swipe up declines a ringing call, and ends a call\n- Two-finger swipe down opens Add call during a call\n- Two-finger swipe up opens the dialpad\n- A command that says which app is in front and what the call is doing\n- Settings for what the swipes do when no call is in front',
  permissions = { 'screen', 'actions', 'input', 'speech', 'system', 'java' },
  commands = {
    { id = 'down', title = 'Swipe down: answer or speaker' },
    { id = 'up', title = 'Swipe up: decline or end' },
    { id = 'addCall', title = 'Two fingers down: add call' },
    { id = 'dialpad', title = 'Two fingers up: dialpad' },
    { id = 'where', title = 'Where am I: the app and the call state' },
  },
  settings = {
    { key = 'downSwipe', type = 'list', title = 'Answer, or switch the speaker', default = 'swipeDown',
      options = {
        { value = 'swipeDown', label = 'Swipe down' },
        { value = 'swipeUp', label = 'Swipe up' },
        { value = 'swipeLeft', label = 'Swipe left' },
        { value = 'swipeRight', label = 'Swipe right' },
        { value = 'twoFingerSwipeDown', label = 'Two fingers down' },
        { value = 'twoFingerSwipeUp', label = 'Two fingers up' },
        { value = 'twoFingerDoubleTap', label = 'Two fingers, double tap' },
        { value = 'twoFingerTripleTap', label = 'Two fingers, triple tap' },
        { value = 'none', label = 'No gesture' },
      } },
    { key = 'upSwipe', type = 'list', title = 'Decline, or end the call', default = 'swipeUp',
      options = {
        { value = 'swipeUp', label = 'Swipe up' },
        { value = 'swipeDown', label = 'Swipe down' },
        { value = 'swipeLeft', label = 'Swipe left' },
        { value = 'swipeRight', label = 'Swipe right' },
        { value = 'twoFingerSwipeDown', label = 'Two fingers down' },
        { value = 'twoFingerSwipeUp', label = 'Two fingers up' },
        { value = 'twoFingerDoubleTap', label = 'Two fingers, double tap' },
        { value = 'twoFingerTripleTap', label = 'Two fingers, triple tap' },
        { value = 'none', label = 'No gesture' },
      } },
    { key = 'addCallSwipe', type = 'list', title = 'Add call, during a call', default = 'twoFingerSwipeDown',
      options = {
        { value = 'twoFingerSwipeDown', label = 'Two fingers down' },
        { value = 'twoFingerSwipeUp', label = 'Two fingers up' },
        { value = 'twoFingerDoubleTap', label = 'Two fingers, double tap' },
        { value = 'twoFingerTripleTap', label = 'Two fingers, triple tap' },
        { value = 'swipeDown', label = 'Swipe down' },
        { value = 'swipeUp', label = 'Swipe up' },
        { value = 'none', label = 'No gesture' },
      } },
    { key = 'dialpadSwipe', type = 'list', title = 'Dialpad, during a call', default = 'twoFingerSwipeUp',
      options = {
        { value = 'twoFingerSwipeUp', label = 'Two fingers up' },
        { value = 'twoFingerSwipeDown', label = 'Two fingers down' },
        { value = 'twoFingerDoubleTap', label = 'Two fingers, double tap' },
        { value = 'twoFingerTripleTap', label = 'Two fingers, triple tap' },
        { value = 'swipeDown', label = 'Swipe down' },
        { value = 'swipeUp', label = 'Swipe up' },
        { value = 'none', label = 'No gesture' },
      } },
    { key = 'downNoCall', type = 'command', title = 'No call: the swipe down runs this command', default = '' },
    { key = 'upNoCall', type = 'command', title = 'No call: the swipe up runs this command', default = '' },
    { key = 'speakerWords', type = 'text', title = 'Words on the speaker button', summary = 'Separated by commas, in any language', default = 'speaker, speakerphone, സ്പീക്കർ' },
  },
}

-- AudioDeviceInfo.TYPE_BUILTIN_SPEAKER
local SPEAKER_TYPE = 2
-- AudioManager modes
local MODE_RINGTONE, MODE_IN_CALL, MODE_IN_COMMUNICATION = 1, 2, 3
local MODE_NAMES = { [0] = 'normal', [1] = 'ringtone', [2] = 'in call', [3] = 'in communication', [4] = 'call screening' }
-- TelephonyManager call states
local CALL_STATE_RINGING, CALL_STATE_OFFHOOK = 1, 2

local DEFAULT_SPEAKER_WORDS = 'speaker, speakerphone, സ്പീക്കർ'
local ANSWER_LABELS = {
  ['answer'] = true,
  ['answer call'] = true,
  ['answer with voice'] = true,
  ['accept'] = true,
  ['accept call'] = true,
}
local DECLINE_LABELS = {
  ['decline'] = true,
  ['decline call'] = true,
  ['reject'] = true,
  ['reject call'] = true,
  ['end call'] = true,
  ['hang up'] = true,
}
local ANSWER_WORDS = { 'answer', 'accept' }
local DECLINE_WORDS = { 'decline', 'reject', 'end call', 'hang up' }

-- Add call, for a conference call. The phone app names it differently from one to another.
local ADD_CALL_LABELS = {
  ['add call'] = true,
  ['add a call'] = true,
  ['add caller'] = true,
  ['add person'] = true,
  ['add participant'] = true,
  ['add to call'] = true,
  ['new call'] = true,
  ['conference'] = true,
  ['conference call'] = true,
  ['merge calls'] = true,
  ['merge'] = true,
  ['കോൾ ചേർക്കുക'] = true,
  ['വിളി ചേർക്കുക'] = true,
  ['പുതിയ കോൾ'] = true,
  ['കോൺഫറൻസ്'] = true,
}
local ADD_CALL_WORDS = { 'add call', 'add a call', 'add caller', 'add participant', 'new call', 'conference', 'merge', 'ചേർക്കുക', 'കോൺഫറൻസ്' }
local ADD_CALL_IDS = { 'addcall', 'add_call', 'addcallbutton', 'newcall', 'merge', 'conference', 'addparticipant' }

-- The dialpad of the in-call screen, for automated menus.
local DIALPAD_LABELS = {
  ['dialpad'] = true,
  ['dial pad'] = true,
  ['keypad'] = true,
  ['key pad'] = true,
  ['show dialpad'] = true,
  ['show dial pad'] = true,
  ['show keypad'] = true,
  ['open dialpad'] = true,
  ['open keypad'] = true,
  ['numbers'] = true,
  ['dtmf'] = true,
  ['ഡയൽപാഡ്'] = true,
  ['കീപാഡ്'] = true,
  ['അക്കങ്ങൾ'] = true,
}
local DIALPAD_WORDS = { 'dialpad', 'dial pad', 'keypad', 'key pad', 'ഡയൽപാഡ്', 'കീപാഡ്' }
local DIALPAD_IDS = { 'dialpad', 'dial_pad', 'keypad', 'key_pad', 'dtmf' }

local MAX_LABEL = 30

-- Screens of a phone app that are about calls but are not a call to answer.
local CALL_APPS = { 'incallui', 'callui', 'telecom' }
local CALL_SCREENS = {
  'incall', 'incoming', 'ringing', 'callactivity', 'calling', 'callui',
  'voip', 'videocall', 'voicecall', 'callscreen',
}
local NOT_CALL_SCREENS = { 'calllog', 'callhistory', 'callsettings', 'callrecord', 'blocklist' }

local Build = nil
local audio = nil
local telephony = nil
local context = nil
local javaTried = false
local onCallWindow = false

local function say(text, interrupt)
  sf.speak(text, { interrupt = interrupt ~= false })
end

local function clean(text)
  if not text then return '' end
  local kept = {}
  local ok = pcall(function()
    for _, code in utf8.codes(text) do
      local mark = (code >= 0x200B and code <= 0x200F)
        or (code >= 0x202A and code <= 0x202E)
        or code == 0x2060
      if not mark then kept[#kept + 1] = utf8.char(code) end
    end
  end)
  local out = ok and table.concat(kept) or text
  return (string.match(out, '^%s*(.-)%s*$'))
end

local function normalize(label)
  local low = label:lower()
  low = low:gsub('%s+', ' ')
  low = low:gsub('^%s+', '')
  low = low:gsub('%s+$', '')
  low = low:gsub('[%.,:%-!]+$', '')
  return low
end

local function labelOf(item)
  local label = clean(item.text)
  if label == '' then label = clean(item.contentDescription) end
  return label
end

-- Characters, not bytes: a Malayalam label is three bytes a letter.
local function labelLength(label)
  local ok, count = pcall(utf8.len, label)
  if ok and count then return count end
  return #label
end

local function currentApp()
  local ok, value = pcall(sf.app)
  if ok and type(value) == 'table' then return value end
  return {}
end

-- Java: SandFly holds the audio and telephony permissions, and a script with the java
-- permission calls into SandFly's own classes, so the same services are available here.
local function connect()
  if javaTried then return audio ~= nil end
  javaTried = true
  local ok, err = pcall(function()
    local SandFlyService = java.import('io.github.aaron_gh.sandfly.screenreader.SandFlyService')
    Build = java.import('android.os.Build')
    context = SandFlyService:getInstance()
    if context == nil then error('the SandFly service is not running') end
    audio = context:getSystemService('audio')
    telephony = context:getSystemService('phone')
  end)
  if not ok then
    print('Call control: Java is not available: ' .. tostring(err))
    audio = nil
    return false
  end
  return audio ~= nil
end

local function audioMode()
  if not connect() then return nil end
  local ok, mode = pcall(function() return audio:getMode() end)
  if ok then return mode end
  return nil
end

local function telephonyState()
  if not connect() or telephony == nil then return nil end
  local ok, state = pcall(function()
    if context:checkSelfPermission('android.permission.READ_PHONE_STATE') ~= 0 then return nil end
    return telephony:getCallState()
  end)
  if ok then return state end
  return nil
end

-- 'ringing', 'incall', 'idle', or nil when Android tells nothing at all.
local function callState()
  local mode = audioMode()
  local phone = telephonyState()
  if mode == nil and phone == nil then return nil end
  if phone == CALL_STATE_RINGING then return 'ringing' end
  if mode == MODE_RINGTONE then return 'ringing' end
  if phone == CALL_STATE_OFFHOOK then return 'incall' end
  if mode == MODE_IN_CALL or mode == MODE_IN_COMMUNICATION then return 'incall' end
  return 'idle'
end

local function waitForState(wanted, ms)
  local waited = 0
  while waited < ms do
    sf.sleep(250)
    waited = waited + 250
    if callState() == wanted then return true end
  end
  return false
end

local function hasWord(text, word)
  return text:find('%f[%a]' .. word .. '%f[%A]') ~= nil
end

local function split(text)
  local list = {}
  for word in (text .. ','):gmatch('([^,\n]+)') do
    word = word:match('^%s*(.-)%s*$')
    if word ~= '' then table.insert(list, word) end
  end
  return list
end

local function speakerWords()
  local ok, text = pcall(sf.settings.get, 'speakerWords')
  if not ok or type(text) ~= 'string' then text = DEFAULT_SPEAKER_WORDS end
  local list = split(text)
  if #list == 0 then list = split(DEFAULT_SPEAKER_WORDS) end
  for index, word in ipairs(list) do list[index] = string.lower(word) end
  return list
end

-- One pass through the screen, so that a command stays inside the time SandFly gives it.
local function scan()
  local ok, items = pcall(function() return sf.screen.findAll({ visible = true }, 200) end)
  if ok and type(items) == 'table' then return items end
  return nil
end

local function signature(items)
  items = items or scan()
  if not items then return '' end
  local parts = {}
  for _, item in ipairs(items) do
    local label = labelOf(item)
    if label ~= '' then parts[#parts + 1] = label end
  end
  return table.concat(parts, '|')
end

local function scoreOf(text, word)
  if text == word then return 3 end
  if text:sub(1, #word) == word then return 2 end
  if text:find(word, 1, true) then return 1 end
  return 0
end

local function press(item)
  if not item then return false end
  local okClick, clicked = pcall(function() return item:click() end)
  if okClick and clicked then return true end
  local okParent, parent = pcall(function() return item:parent() end)
  if okParent and parent then
    local okParentClick, parentClicked = pcall(function() return parent:click() end)
    if okParentClick and parentClicked then return true end
  end
  local okTap, tapped = pcall(function() return item:tap() end)
  return okTap and tapped == true
end

-- A button found by its view id first, then by its label: an exact label wins over one that
-- starts with it, which wins over one that only contains it.
local function pressByHints(labels, words, ids, avoid)
  local items = scan()
  if not items then return false end
  local best, bestScore = nil, 0
  for _, item in ipairs(items) do
    local id = string.lower(item.id or '')
    if id ~= '' then
      for _, hint in ipairs(ids) do
        if id:find(hint, 1, true) then return press(item) end
      end
    end
    local label = labelOf(item)
    if label ~= '' and labelLength(label) <= MAX_LABEL and not (avoid and label:lower():find(avoid, 1, true)) then
      local low = string.lower(label)
      local score = 0
      if labels[normalize(label)] then
        score = 4
      else
        for _, word in ipairs(words) do
          local value = scoreOf(low, word)
          if value > score then score = value end
        end
      end
      if score > bestScore then best, bestScore = item, score end
    end
  end
  if best then return press(best) end
  return false
end

local function findButton(words, labels, avoid)
  local items = scan()
  if not items then return nil end
  local best, bestScore = nil, 0
  for _, item in ipairs(items) do
    local label = labelOf(item)
    if label ~= '' and labelLength(label) <= MAX_LABEL and not (avoid and label:lower():find(avoid, 1, true)) then
      local low = string.lower(label)
      local score = 0
      if labels[normalize(label)] then
        score = 4
      else
        for _, word in ipairs(words) do
          local value = scoreOf(low, word)
          if value > score then score = value end
        end
      end
      if score > bestScore then best, bestScore = item, score end
    end
  end
  return best
end

local function findSpeaker()
  local items = scan()
  if not items then return nil end
  local list = speakerWords()
  local best, bestScore = nil, 0
  for _, item in ipairs(items) do
    local id = string.lower(item.id or '')
    if id:find('speaker', 1, true) then return item end
    local text = string.lower(labelOf(item))
    if text ~= '' then
      for _, word in ipairs(list) do
        local score = scoreOf(text, word)
        if score > bestScore then best, bestScore = item, score end
        if score == 3 then return item end
      end
    end
  end
  return best
end

-- true when the speaker is on, false when it is off, nil when the button does not say.
local function readState(item)
  if not item then return nil end
  local current = item
  local ok, fresh = pcall(function() return item:refresh() end)
  if ok and fresh then current = fresh end
  if current.checkable then return current.checked == true end
  if current.selected then return true end
  local state = current.stateDescription
  if state and state ~= '' then
    local low = string.lower(state)
    if hasWord(low, 'off') or low:find('ഓഫ്') then return false end
    if hasWord(low, 'on') or low:find('ഓൺ') then return true end
  end
  local text = string.lower((current.text or '') .. ' ' .. (current.contentDescription or ''))
  if hasWord(text, 'off') or text:find('ഓഫ്') then return false end
  if hasWord(text, 'on') or text:find('ഓൺ') then return true end
  return nil
end

local function speakerFromAndroid()
  if not connect() then return nil end
  local ok, on = pcall(function()
    if Build.VERSION.SDK_INT >= 31 then
      local device = audio:getCommunicationDevice()
      if device == nil then return nil end
      return device:getType() == SPEAKER_TYPE
    end
    return audio:isSpeakerphoneOn()
  end)
  if ok then return on end
  return nil
end

local function setSpeakerFromAndroid(want)
  if not connect() then return false end
  local ok, done = pcall(function()
    if Build.VERSION.SDK_INT >= 31 then
      if not want then
        audio:clearCommunicationDevice()
        return true
      end
      local devices = audio:getAvailableCommunicationDevices()
      local count = devices:size()
      for index = 0, count - 1 do
        local device = devices:get(index)
        if device:getType() == SPEAKER_TYPE then
          return audio:setCommunicationDevice(device) == true
        end
      end
      return false
    end
    audio:setSpeakerphoneOn(want)
    return true
  end)
  if not ok then
    print('Call control: Android would not set the speaker: ' .. tostring(done))
    return false
  end
  return done == true
end

-- The call screen's own speaker button first, since it is the switch the phone app listens to.
-- Android's audio route is the fallback: during a call the phone app owns the audio mode, so a
-- screen reader's request can be refused.
local function toggleSpeaker()
  local item = findSpeaker()
  local before = readState(item)
  if before == nil then before = speakerFromAndroid() end

  if item then
    if press(item) then
      sf.sleep(350)
      local after = readState(item)
      if after == nil then after = speakerFromAndroid() end
      if after ~= nil and after ~= before then
        say(after and 'Speaker on' or 'Speaker off')
        return
      end
      if after ~= nil and before == nil then
        say(after and 'Speaker on' or 'Speaker off')
        return
      end
      say('Speaker button pressed')
      return
    end
  end

  local want = before ~= true
  if setSpeakerFromAndroid(want) then
    sf.sleep(250)
    if speakerFromAndroid() == want then
      say(want and 'Speaker on' or 'Speaker off')
      return
    end
  end
  say('Could not change the speaker')
end

local function sandflyCommand(patterns, fallback)
  local ok, list = pcall(sf.commands.list)
  if ok and type(list) == 'table' then
    for _, command in ipairs(list) do
      local title = (command.title or ''):lower()
      local id = (command.id or ''):lower()
      for _, pattern in ipairs(patterns) do
        if title:find(pattern, 1, true) or id:find(pattern, 1, true) then return command.id end
      end
    end
  end
  return fallback
end

local ANSWER_COMMAND = sandflyCommand({ 'answer call' }, 'ANSWER_CALL')
local END_COMMAND = sandflyCommand({ 'end call' }, 'END_CALL')

local function runSandfly(id)
  if not id or id == '' then return false end
  local ok, ran = pcall(sf.commands.run, id)
  if ok and ran then return true end
  print('Call control: command failed: ' .. tostring(id))
  return false
end

-- The gestures come from the settings, so they can be changed without editing the script.
local GESTURE_SETTINGS = {
  { key = 'downSwipe', command = 'down' },
  { key = 'upSwipe', command = 'up' },
  { key = 'addCallSwipe', command = 'addCall' },
  { key = 'dialpadSwipe', command = 'dialpad' },
}

local bound = {}

local function gestureOf(key)
  local ok, value = pcall(sf.settings.get, key)
  if ok and type(value) == 'string' then return value end
  return nil
end

local function applyGesture(command, gesture)
  local previous = bound[command]
  if previous == gesture then return end
  if previous then
    pcall(sf.unbind, command, { gesture = previous })
    bound[command] = nil
  end
  if gesture and gesture ~= '' and gesture ~= 'none' then
    local ok, err = pcall(sf.bind, command, { gesture = gesture })
    if ok then
      bound[command] = gesture
    else
      print('Call control: could not bind ' .. tostring(gesture) .. ' to ' .. command .. ': ' .. tostring(err))
    end
  end
end

local function applyAll()
  for _, entry in ipairs(GESTURE_SETTINGS) do
    applyGesture(entry.command, gestureOf(entry.key))
  end
end

pcall(function()
  sf.onSettingChange(function(key, value)
    for _, entry in ipairs(GESTURE_SETTINGS) do
      if entry.key == key then
        applyGesture(entry.command, type(value) == 'string' and value or nil)
      end
    end
  end)
end)

-- Whether the screen in front is a call, kept up to date by SandFly's own window hooks, so a
-- command can hand the gesture back with a plain false and no call into SandFly at all. Any
-- screen that looks like a call counts, whatever app it belongs to; screens of a phone app that
-- only list or set up calls are left out.
local function looksLikeCall(app)
  local package = (app.package or ''):lower()
  local activity = (app.activity or ''):lower()
  local window = (app.window or ''):lower()
  local screen = activity .. ' ' .. window
  for _, hint in ipairs(NOT_CALL_SCREENS) do
    if screen:find(hint, 1, true) then return false end
  end
  for _, hint in ipairs(CALL_SCREENS) do
    if screen:find(hint, 1, true) then return true end
  end
  if screen:find('call', 1, true) or screen:find('voip', 1, true) then return true end
  for _, hint in ipairs(CALL_APPS) do
    if package:find(hint, 1, true) then return true end
  end
  return false
end

local function remember(app)
  onCallWindow = looksLikeCall(app or {})
end

-- Handing the gesture back: SandFly then runs what the gesture normally runs, such as the reading
-- control for a one-finger swipe or a scroll for a two-finger one. A command chosen in the
-- settings runs instead, if there is one.
local function passThrough(key)
  if key then
    local ok, chosen = pcall(sf.settings.get, key)
    if ok and type(chosen) == 'string' and chosen ~= '' then
      local ran = pcall(sf.commands.run, chosen)
      if ran then return true end
    end
  end
  return false
end

local function guarded(body)
  return function(...)
    local ok, result = pcall(body, ...)
    if not ok then
      print('Call control: error: ' .. tostring(result))
      return false
    end
    return result
  end
end

-- Opens a screen of the call, such as Add call or the dialpad, and says plainly whether it opened.
local function openCallControl(control)
  local before = signature()
  if not pressByHints(control.labels, control.words, control.ids) then
    say(control.missing)
    return
  end
  sf.sleep(400)
  if signature() ~= before then say(control.opened) else say(control.pressed) end
end

local ADD_CALL = {
  labels = ADD_CALL_LABELS,
  words = ADD_CALL_WORDS,
  ids = ADD_CALL_IDS,
  missing = 'No add call button on this screen',
  opened = 'Add call',
  pressed = 'Add call button pressed',
}
local DIALPAD = {
  labels = DIALPAD_LABELS,
  words = DIALPAD_WORDS,
  ids = DIALPAD_IDS,
  missing = 'No dialpad button on this screen',
  opened = 'Dialpad',
  pressed = 'Dialpad button pressed',
}

-- Answer, decline and end through SandFly's own commands, which use Telecom or the call's
-- notification, and check afterwards that the call really changed.
local function answerNow(known)
  if not runSandfly(ANSWER_COMMAND) then press(findButton(ANSWER_WORDS, ANSWER_LABELS, 'message')) end
  if known then
    if waitForState('incall', 2500) then say('Answered') else say('Could not answer the call') end
  else
    sf.sleep(700)
    if findButton(ANSWER_WORDS, ANSWER_LABELS, 'message') then say('Could not answer the call') else say('Answered') end
  end
end

local function endNow(known, ringing)
  if not runSandfly(END_COMMAND) then press(findButton(DECLINE_WORDS, DECLINE_LABELS)) end
  if known then
    if waitForState('idle', 2500) then
      say(ringing and 'Call declined' or 'Call ended')
    else
      say(ringing and 'Could not decline the call' or 'Could not end the call')
    end
  else
    sf.sleep(700)
    if findButton(DECLINE_WORDS, DECLINE_LABELS) then
      say(ringing and 'Could not decline the call' or 'Could not end the call')
    else
      say(ringing and 'Call declined' or 'Call ended')
    end
  end
end

sf.onCommand('down', guarded(function()
  local state = callState()
  if not onCallWindow and (state == nil or state == 'idle') then
    return passThrough('downNoCall')
  end
  if state == 'incall' then
    if onCallWindow or findSpeaker() then
      toggleSpeaker()
      return true
    end
    return passThrough('downNoCall')
  end
  if state == nil and onCallWindow then
    -- The call state cannot be read: a speaker button means a call in progress, else a ringing one.
    if findSpeaker() then toggleSpeaker() else answerNow(false) end
    return true
  end
  -- A call is ringing, or a call screen is in front and its state cannot be read: answer it.
  if not onCallWindow and not findButton(ANSWER_WORDS, ANSWER_LABELS, 'message') then
    return passThrough('downNoCall')
  end
  answerNow(state ~= nil)
  return true
end))

sf.onCommand('up', guarded(function()
  local state = callState()
  if not onCallWindow and (state == nil or state == 'idle') then
    return passThrough('upNoCall')
  end
  -- A call is ringing or running: only act where the call can be seen, so that a swipe in another
  -- app never ends a call by surprise.
  if not onCallWindow and not findButton(DECLINE_WORDS, DECLINE_LABELS) then
    return passThrough('upNoCall')
  end
  endNow(state ~= nil, state == 'ringing')
  return true
end))

sf.onCommand('addCall', guarded(function()
  if not onCallWindow then return passThrough(nil) end
  if callState() == 'ringing' then return passThrough(nil) end
  openCallControl(ADD_CALL)
  return true
end))

sf.onCommand('dialpad', guarded(function()
  if not onCallWindow then return passThrough(nil) end
  if callState() == 'ringing' then return passThrough(nil) end
  openCallControl(DIALPAD)
  return true
end))

sf.onCommand('where', guarded(function()
  local app = currentApp()
  local parts = {}
  if app.package then
    parts[#parts + 1] = (app.label or 'This app') .. ', ' .. app.package
    if app.activity then parts[#parts + 1] = 'activity ' .. tostring(app.activity) end
    if app.window then parts[#parts + 1] = 'window ' .. tostring(app.window) end
    parts[#parts + 1] = onCallWindow and 'this looks like a call screen' or 'this is not a call screen'
  else
    parts[#parts + 1] = 'No app in front'
  end
  local state = callState()
  if state == 'ringing' then
    parts[#parts + 1] = 'a call is ringing'
  elseif state == 'incall' then
    parts[#parts + 1] = 'a call is in progress'
  elseif state == 'idle' then
    parts[#parts + 1] = 'no call'
  else
    parts[#parts + 1] = 'the call state cannot be read'
  end
  local mode = audioMode()
  parts[#parts + 1] = 'audio mode ' .. tostring(MODE_NAMES[mode] or mode or 'unknown')
  say(table.concat(parts, ', '), true)
end))

pcall(function() remember(currentApp()) end)
pcall(function() sf.onWindowChange(function(app) remember(app) end) end)
pcall(function() sf.onAppEnter(function(app) remember(app) end) end)
pcall(function() sf.onAppLeave(function(app) remember(app) end) end)

applyAll()
