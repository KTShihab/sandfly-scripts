-- Telegram
-- Script API version 8
--
-- A list of Telegram chats and channels in the reading control called Chats,
-- and a gesture for each of them.
--
-- Focus anything, select the Chats reading control and swipe up or down:
--   "3 chats added"        double-tap says the names and their gestures
--   "Open News"            double-tap opens that chat or channel in Telegram
--   "Gesture for News"     double-tap to give that chat a gesture, or to take
--                          its gesture away
--   "Add a chat"           a username, a number or an invite link, and a name
--   "Remove a chat"        picks a chat and removes it
--
-- A chat is a username such as @keralanews, a phone number with the country
-- code such as 919876543210, or an invite link such as
-- https://t.me/+AbCdEfGhIjK.
--
-- The first 10 chats can have a gesture. SandFly needs one command in the
-- manifest for each gesture, and the manifest is fixed when the script loads,
-- so a new chat takes a gesture as soon as it is one of the first 10.

local manifest = {
  id = 'shihab.home.chat.action',
  name = 'Telegram',
  author = 'Shihabudheen K.T',
  version = '4.1',
  minApiVersion = 8,
  testedApiVersion = 8,
  description = 'Keeps a list of Telegram chats and channels in a reading control called Chats, so the chats you open most are a swipe away instead of on the home screen. Add a chat by its username or phone number and give it a name, give each one a gesture, and open it from the control.\n\nFeatures:\n- A reading control named Chats that lists the saved chats\n- Open a chat from the list, or run the gesture it was given\n- Add a chat by username or phone number, with a country code\n- Remove a chat, or hear how many are saved\n- A command for each saved chat, to put on a gesture or in the Actions menu\n- The same list in the Actions menu, if that setting is turned on',
  permissions = { 'input', 'screen', 'speech', 'dialogs', 'system' },
  settings = {
    { key = 'country', type = 'text', title = 'Country code', default = '91',
      summary = 'Added to a number that is given without it' },
    { key = 'actions', type = 'switch', title = 'Also list the chats in the Actions menu',
      default = false },
  },
  commands = {
    { id = 'add', title = 'Add a chat' },
    { id = 'remove', title = 'Remove a chat' },
    { id = 'say', title = 'Say the chats' },
    { id = 'slot1', title = 'Chat 1' },
    { id = 'slot2', title = 'Chat 2' },
    { id = 'slot3', title = 'Chat 3' },
    { id = 'slot4', title = 'Chat 4' },
    { id = 'slot5', title = 'Chat 5' },
    { id = 'slot6', title = 'Chat 6' },
    { id = 'slot7', title = 'Chat 7' },
    { id = 'slot8', title = 'Chat 8' },
    { id = 'slot9', title = 'Chat 9' },
    { id = 'slot10', title = 'Chat 10' },
  },
  readingControls = {
    { id = 'chats', title = 'Chats' },
  },
}

local SLOTS = 10

local chats = {}
local country = '91'
local listInActions = false
local bound = {}

-- The gestures to offer, in groups so the list stays short to swipe through.
-- The name is the one SandFly knows the gesture by, and the label is what
-- SandFly says.

local gestureGroups = {
  {
    key = 'one',
    label = 'One finger taps and swipes',
    warn = true,
    gestures = {
      { 'doubleTap', 'Double tap' },
      { 'doubleTapAndHold', 'Double tap and hold' },
      { 'tripleTap', 'Triple tap' },
      { 'quadrupleTap', 'Four taps' },
      { 'swipeUp', 'Swipe up' },
      { 'swipeDown', 'Swipe down' },
      { 'swipeLeft', 'Swipe left' },
      { 'swipeRight', 'Swipe right' },
      { 'swipeUpThenDown', 'Swipe up then down' },
      { 'swipeDownThenUp', 'Swipe down then up' },
      { 'swipeLeftThenRight', 'Swipe left then right' },
      { 'swipeRightThenLeft', 'Swipe right then left' },
      { 'swipeUpThenRight', 'Swipe up then right' },
      { 'swipeUpThenLeft', 'Swipe up then left' },
      { 'swipeDownThenRight', 'Swipe down then right' },
      { 'swipeDownThenLeft', 'Swipe down then left' },
      { 'swipeRightThenUp', 'Swipe right then up' },
      { 'swipeRightThenDown', 'Swipe right then down' },
      { 'swipeLeftThenUp', 'Swipe left then up' },
      { 'swipeLeftThenDown', 'Swipe left then down' },
    },
  },
  {
    key = 'two',
    label = 'Two fingers',
    gestures = {
      { 'twoFingerTap', 'Two finger tap' },
      { 'twoFingerDoubleTap', 'Two finger double tap' },
      { 'twoFingerTripleTap', 'Two finger triple tap' },
      { 'twoFingerTapAndHold', 'Two finger tap and hold' },
      { 'twoFingerDoubleTapAndHold', 'Two finger double tap and hold' },
      { 'twoFingerTripleTapAndHold', 'Two finger triple tap and hold' },
      { 'twoFingerSwipeUp', 'Two finger swipe up' },
      { 'twoFingerSwipeDown', 'Two finger swipe down' },
      { 'twoFingerSwipeLeft', 'Two finger swipe left' },
      { 'twoFingerSwipeRight', 'Two finger swipe right' },
      { 'twoFingerSwipeUpThenRight', 'Two finger swipe up then right' },
      { 'twoFingerSwipeUpThenLeft', 'Two finger swipe up then left' },
      { 'twoFingerSwipeDownThenRight', 'Two finger swipe down then right' },
      { 'twoFingerSwipeDownThenLeft', 'Two finger swipe down then left' },
      { 'twoFingerSwipeRightThenUp', 'Two finger swipe right then up' },
      { 'twoFingerSwipeRightThenDown', 'Two finger swipe right then down' },
      { 'twoFingerSwipeLeftThenUp', 'Two finger swipe left then up' },
      { 'twoFingerSwipeLeftThenDown', 'Two finger swipe left then down' },
      { 'twoFingerRotateClockwise', 'Two finger turn clockwise' },
      { 'twoFingerRotateCounterclockwise', 'Two finger turn anticlockwise' },
    },
  },
  {
    key = 'three',
    label = 'Three fingers',
    gestures = {
      { 'threeFingerTap', 'Three finger tap' },
      { 'threeFingerDoubleTap', 'Three finger double tap' },
      { 'threeFingerTripleTap', 'Three finger triple tap' },
      { 'threeFingerQuadrupleTap', 'Three finger four taps' },
      { 'threeFingerTapAndHold', 'Three finger tap and hold' },
      { 'threeFingerDoubleTapAndHold', 'Three finger double tap and hold' },
      { 'threeFingerTripleTapAndHold', 'Three finger triple tap and hold' },
      { 'threeFingerSwipeUp', 'Three finger swipe up' },
      { 'threeFingerSwipeDown', 'Three finger swipe down' },
      { 'threeFingerSwipeLeft', 'Three finger swipe left' },
      { 'threeFingerSwipeRight', 'Three finger swipe right' },
    },
  },
  {
    key = 'four',
    label = 'Four fingers',
    gestures = {
      { 'fourFingerTap', 'Four finger tap' },
      { 'fourFingerDoubleTap', 'Four finger double tap' },
      { 'fourFingerTripleTap', 'Four finger triple tap' },
      { 'fourFingerDoubleTapAndHold', 'Four finger double tap and hold' },
      { 'fourFingerSwipeUp', 'Four finger swipe up' },
      { 'fourFingerSwipeDown', 'Four finger swipe down' },
      { 'fourFingerSwipeLeft', 'Four finger swipe left' },
      { 'fourFingerSwipeRight', 'Four finger swipe right' },
    },
  },
  {
    key = 'edge',
    label = 'Screen edges',
    gestures = {
      { 'edgeSwipeUpFromBottom', 'Swipe up from the bottom edge' },
      { 'edgeLongSwipeUpFromBottom', 'Long swipe up from the bottom edge' },
      { 'edgeSwipeDownFromTopLeft', 'Swipe down from the top left corner' },
      { 'edgeLongSwipeDownFromTopLeft', 'Long swipe down from the top left corner' },
      { 'edgeSwipeDownFromTopRight', 'Swipe down from the top right corner' },
      { 'edgeLongSwipeDownFromTopRight', 'Long swipe down from the top right corner' },
      { 'edgeSwipeRightFromLeftTop', 'Swipe right from the top of the left edge' },
      { 'edgeLongSwipeRightFromLeftTop', 'Long swipe right from the top of the left edge' },
      { 'edgeSwipeRightFromLeftBottom', 'Swipe right from the bottom of the left edge' },
      { 'edgeLongSwipeRightFromLeftBottom', 'Long swipe right from the bottom of the left edge' },
      { 'edgeSwipeLeftFromRightTop', 'Swipe left from the top of the right edge' },
      { 'edgeLongSwipeLeftFromRightTop', 'Long swipe left from the top of the right edge' },
      { 'edgeSwipeLeftFromRightBottom', 'Swipe left from the bottom of the right edge' },
      { 'edgeLongSwipeLeftFromRightBottom', 'Long swipe left from the bottom of the right edge' },
      { 'edgeSwipeUpAlongLeft', 'Swipe up along the left edge' },
      { 'edgeSwipeDownAlongLeft', 'Swipe down along the left edge' },
      { 'edgeSwipeUpAlongRight', 'Swipe up along the right edge' },
      { 'edgeSwipeDownAlongRight', 'Swipe down along the right edge' },
      { 'edgeSwipeLeftAlongTop', 'Swipe left along the top edge' },
      { 'edgeSwipeRightAlongTop', 'Swipe right along the top edge' },
      { 'edgeSwipeLeftAlongBottom', 'Swipe left along the bottom edge' },
      { 'edgeSwipeRightAlongBottom', 'Swipe right along the bottom edge' },
    },
  },
  {
    key = 'corner',
    label = 'Screen corners',
    gestures = {
      { 'cornerTapTopLeft', 'Tap the top left corner' },
      { 'cornerDoubleTapTopLeft', 'Double tap the top left corner' },
      { 'cornerTripleTapTopLeft', 'Triple tap the top left corner' },
      { 'cornerDoubleTapAndHoldTopLeft', 'Double tap and hold the top left corner' },
      { 'cornerTripleTapAndHoldTopLeft', 'Triple tap and hold the top left corner' },
      { 'cornerTapTopRight', 'Tap the top right corner' },
      { 'cornerDoubleTapTopRight', 'Double tap the top right corner' },
      { 'cornerTripleTapTopRight', 'Triple tap the top right corner' },
      { 'cornerDoubleTapAndHoldTopRight', 'Double tap and hold the top right corner' },
      { 'cornerTripleTapAndHoldTopRight', 'Triple tap and hold the top right corner' },
      { 'cornerTapBottomLeft', 'Tap the bottom left corner' },
      { 'cornerDoubleTapBottomLeft', 'Double tap the bottom left corner' },
      { 'cornerTripleTapBottomLeft', 'Triple tap the bottom left corner' },
      { 'cornerDoubleTapAndHoldBottomLeft', 'Double tap and hold the bottom left corner' },
      { 'cornerTripleTapAndHoldBottomLeft', 'Triple tap and hold the bottom left corner' },
      { 'cornerTapBottomRight', 'Tap the bottom right corner' },
      { 'cornerDoubleTapBottomRight', 'Double tap the bottom right corner' },
      { 'cornerTripleTapBottomRight', 'Triple tap the bottom right corner' },
      { 'cornerDoubleTapAndHoldBottomRight', 'Double tap and hold the bottom right corner' },
      { 'cornerTripleTapAndHoldBottomRight', 'Triple tap and hold the bottom right corner' },
    },
  },
  {
    key = 'fingerprint',
    label = 'Fingerprint sensor',
    gestures = {
      { 'fingerprintSwipeUp', 'Swipe up on the fingerprint sensor' },
      { 'fingerprintSwipeDown', 'Swipe down on the fingerprint sensor' },
      { 'fingerprintSwipeLeft', 'Swipe left on the fingerprint sensor' },
      { 'fingerprintSwipeRight', 'Swipe right on the fingerprint sensor' },
    },
  },
}

local gestureLabels = {}
local groupByKey = {}
for g = 1, #gestureGroups do
  local group = gestureGroups[g]
  groupByKey[group.key] = group
  for k = 1, #group.gestures do
    gestureLabels[group.gestures[k][1]] = group.gestures[k][2]
  end
end

local function gestureLabel(name)
  if name == nil then return 'none' end
  return gestureLabels[name] or name
end

local function trim(text)
  if text == nil then return '' end
  return (text:gsub('^%s+', ''):gsub('%s+$', ''))
end

local function slotId(index)
  return 'slot' .. index
end

local function load()
  country = sf.settings.get('country')
  listInActions = sf.settings.get('actions')
  chats = {}
  local saved = sf.storage.get('telegramChats', {})
  if type(saved) == 'table' then
    for i = 1, #saved do
      local one = saved[i]
      if type(one) == 'table' and type(one.name) == 'string' and type(one.who) == 'string' then
        if one.name ~= '' and one.who ~= '' then
          local gesture = nil
          if type(one.gesture) == 'string' and gestureLabels[one.gesture] then
            gesture = one.gesture
          end
          chats[#chats + 1] = { name = one.name, who = one.who, gesture = gesture }
        end
      end
    end
  end
  bound = {}
  local savedBound = sf.storage.get('boundGestures', {})
  if type(savedBound) == 'table' then
    for i = 1, SLOTS do
      local name = savedBound[slotId(i)]
      if type(name) == 'string' and gestureLabels[name] then
        bound[slotId(i)] = name
      end
    end
  end
end

local function save()
  sf.storage.set('telegramChats', chats)
end

local function saveBound()
  sf.storage.set('boundGestures', bound)
end

-- Make the gestures SandFly has match the ones the chats have. Called when the
-- script loads, and after a chat is added, removed or given a gesture. With
-- force, every chat that has a gesture is given it again, in case SandFly
-- lost it; a gesture SandFly already has for that command is set again
-- without harm.

local function syncBindings(force)
  local changed = false
  for i = 1, SLOTS do
    local want = nil
    if chats[i] then want = chats[i].gesture end
    local have = bound[slotId(i)]
    if want ~= have or (force and want) then
      if have and have ~= want then
        local ok, err = pcall(sf.unbind, slotId(i), { gesture = have })
        if not ok then sf.log('Could not remove the gesture from ' .. slotId(i) .. ': ' .. tostring(err)) end
      end
      if want then
        local ok, err = pcall(sf.bind, slotId(i), { gesture = want })
        if not ok then
          sf.log('Could not give ' .. slotId(i) .. ' the gesture ' .. want .. ': ' .. tostring(err))
          want = nil
        end
      end
      bound[slotId(i)] = want
      changed = true
    end
  end
  if changed then saveBound() end
end

local function countText()
  local count = #chats
  if count == 0 then return 'No chats added yet' end
  if count == 1 then return '1 chat added' end
  return count .. ' chats added'
end

local function sayChats()
  if #chats == 0 then
    sf.speak('No chats added yet.')
    return
  end
  local parts = {}
  for i = 1, #chats do
    local one = chats[i]
    if one.gesture then
      parts[i] = one.name .. ', ' .. gestureLabel(one.gesture)
    else
      parts[i] = one.name .. ', no gesture'
    end
  end
  sf.speak(countText() .. ': ' .. table.concat(parts, '; ') .. '.')
end

-- Open a tg:// address. Android sends it to whichever Telegram is installed;
-- if that fails, the known Telegram apps are tried by package.

local function view(data)
  local ok, opened = pcall(sf.system.startActivity, {
    action = 'android.intent.action.VIEW',
    data = data,
  })
  if ok and opened then return true end
  local packages = {
    'org.telegram.messenger',
    'org.telegram.messenger.web',
    'org.thunderdog.challegram',
    'org.telegram.plus',
  }
  for i = 1, #packages do
    local worked, did = pcall(sf.system.startActivity, {
      action = 'android.intent.action.VIEW',
      data = data,
      package = packages[i],
    })
    if worked and did then return true end
  end
  return false
end

local function openWeb(url)
  local ok, opened = pcall(sf.system.openUrl, url)
  return ok and opened
end

-- What to open: a link as it is, a number as a chat with that number, or a
-- username as that chat or channel.

local function open(who)
  local raw = trim(who)
  if raw == '' then
    sf.speak('That chat has no username or link saved.')
    return
  end
  local low = string.lower(raw)
  if string.find(low, '^tg://') then
    if view(raw) then return end
    sf.speak('Telegram did not open.')
    return
  end
  if string.find(low, '^https?://') then
    if openWeb(raw) then return end
    sf.speak('The link did not open.')
    return
  end
  if string.find(low, 't%.me/') then
    if openWeb('https://' .. raw) then return end
    sf.speak('The link did not open.')
    return
  end
  local handle = raw
  if string.sub(handle, 1, 1) == '@' then handle = string.sub(handle, 2) end
  handle = trim(handle)
  if handle == '' then
    sf.speak('That chat has no username or link saved.')
    return
  end
  local number = string.gsub(handle, '%D', '')
  local named = string.find(handle, '%a') ~= nil or string.find(handle, '_') ~= nil
  if not named and number ~= '' then
    local code = string.gsub(country or '', '%D', '')
    if code ~= '' then
      if #number == 10 then
        number = code .. number
      elseif #number == 11 and string.sub(number, 1, 1) == '0' then
        number = code .. string.sub(number, 2)
      end
    end
    if view('tg://resolve?phone=' .. number) then return end
    if openWeb('https://t.me/+' .. number) then return end
    sf.speak('Telegram did not open.')
    return
  end
  if view('tg://resolve?domain=' .. handle) then return end
  if openWeb('https://t.me/' .. handle) then return end
  sf.speak('Telegram did not open.')
end

-- Give one chat a gesture, or take its gesture away. The gesture is chosen
-- from a list, because a script can't take a gesture the user performs: the
-- API gives gestures by name only.

local function setGesture(index)
  local chat = chats[index]
  if not chat then return end
  if index > SLOTS then
    sf.speak('Only the first ' .. SLOTS .. ' chats can have a gesture. Move this chat up by removing one above it.')
    return
  end
  local current = chat.gesture
  local groups = { { value = 'none', label = 'No gesture' } }
  for k = 1, #gestureGroups do
    groups[#groups + 1] = { value = gestureGroups[k].key, label = gestureGroups[k].label }
  end
  local groupKey = sf.ui.choose('Gesture for ' .. chat.name, groups)
  if not groupKey then return end
  if groupKey == 'none' then
    if not current then
      sf.speak(chat.name .. ' has no gesture.')
      return
    end
    local ok, err = pcall(sf.unbind, slotId(index), { gesture = current })
    if not ok then
      sf.speak('SandFly would not remove the gesture: ' .. tostring(err))
      return
    end
    chat.gesture = nil
    bound[slotId(index)] = nil
    save()
    saveBound()
    sf.speak('The gesture for ' .. chat.name .. ' is removed.')
    return
  end
  local group = groupByKey[groupKey]
  if not group then return end
  local choices = {}
  for k = 1, #group.gestures do
    choices[k] = { value = group.gestures[k][1], label = group.gestures[k][2] }
  end
  local gesture = sf.ui.choose('Gesture for ' .. chat.name, choices, { selected = current })
  if not gesture then return end
  if gesture == current then
    sf.speak(chat.name .. ' already opens with ' .. gestureLabel(gesture) .. '.')
    return
  end
  for k = 1, #chats do
    if k ~= index and chats[k].gesture == gesture then
      sf.speak(gestureLabel(gesture) .. ' is already used by ' .. chats[k].name .. '. Remove it there first.')
      return
    end
  end
  local ok, err = pcall(sf.bind, slotId(index), { gesture = gesture })
  if not ok then
    sf.speak('SandFly would not take that gesture: ' .. tostring(err))
    return
  end
  if current then
    local removed, problem = pcall(sf.unbind, slotId(index), { gesture = current })
    if not removed then sf.log('Could not remove the old gesture: ' .. tostring(problem)) end
  end
  chat.gesture = gesture
  bound[slotId(index)] = gesture
  save()
  saveBound()
  local said = chat.name .. ' now opens with ' .. gestureLabel(gesture) .. '. Close this and try the gesture.'
  if group.warn then
    said = said .. ' This is a one finger gesture, which SandFly may use for something else, so it now does this instead.'
  end
  sf.speak(said)
end

-- Add a chat: two fields and a Save button in one dialog.

local function addChat()
  local saved = false
  local form = sf.ui.dialog({
    title = 'Add a chat',
    items = {
      { type = 'edit', id = 'who', label = 'Username, number or invite link',
        hint = 'For example @keralanews, 919876543210, or https://t.me/+AbCdEf' },
      { type = 'edit', id = 'name', label = 'Name for the chat',
        hint = 'What SandFly says for this chat' },
      { type = 'button', id = 'save', label = 'Save', close = true,
        onClick = function() saved = true end },
    },
  })
  local values = form:wait()
  if not saved or not values then return end
  local who = trim(values.who)
  local name = trim(values.name)
  if who == '' then
    sf.speak('Nothing saved. The username or link was empty.')
    return
  end
  if name == '' then name = who end
  local key = string.lower(who)
  for i = 1, #chats do
    if string.lower(trim(chats[i].who)) == key then
      chats[i].name = name
      save()
      sf.speak('Updated ' .. name .. '. ' .. countText() .. '.')
      return
    end
  end
  chats[#chats + 1] = { name = name, who = who }
  save()
  local said = 'Saved ' .. name .. '. ' .. countText() .. '.'
  if #chats > SLOTS then
    said = said .. ' Only the first ' .. SLOTS .. ' chats can have a gesture.'
  end
  sf.speak(said)
end

local function removeChat()
  if #chats == 0 then
    sf.speak('No chats to remove.')
    return
  end
  local choices = {}
  for i = 1, #chats do
    local one = chats[i]
    local label = one.name
    if one.gesture then label = label .. ', ' .. gestureLabel(one.gesture) end
    choices[i] = { value = i, label = label }
  end
  local pick = sf.ui.choose('Remove which chat?', choices)
  if not pick then return end
  local name = ''
  if chats[pick] then name = chats[pick].name end
  if name == '' then return end
  if not sf.ui.confirm('Remove ' .. name .. '?') then return end
  table.remove(chats, pick)
  save()
  -- The chats below move up a place, so their gestures move with them.
  syncBindings()
  sf.speak('Removed ' .. name .. '. ' .. countText() .. '.')
end

-- The reading control: the count, then the chats, then a gesture for each
-- chat, then Add and Remove.

sf.onReadingControl('chats', function(item)
  local list = { { title = countText(), run = function() sayChats() end } }
  for i = 1, #chats do
    local who = chats[i].who
    list[#list + 1] = {
      title = 'Open ' .. chats[i].name,
      run = function() open(who) end,
    }
  end
  for i = 1, #chats do
    if i > SLOTS then break end
    local index = i
    local name = chats[i].name
    local said = 'Gesture for ' .. name .. ': ' .. gestureLabel(chats[i].gesture)
    list[#list + 1] = {
      title = said,
      run = function() setGesture(index) end,
    }
  end
  list[#list + 1] = { title = 'Add a chat', run = addChat }
  if #chats > 0 then
    list[#list + 1] = { title = 'Remove a chat', run = removeChat }
  end
  return list
end)

-- Optional: the same chats in the Actions menu of the focused item.

sf.onActions(function(item)
  if not listInActions or #chats == 0 then return nil end
  local list = {}
  for i = 1, #chats do
    if i > 10 then break end
    local who = chats[i].who
    list[i] = { title = 'Open ' .. chats[i].name, run = function() open(who) end }
  end
  return list
end)

-- A gesture runs one of the ten chat commands.

for i = 1, SLOTS do
  local index = i
  sf.onCommand(slotId(i), function(event)
    local chat = chats[index]
    if not chat then
      sf.speak('No chat is set for this gesture.')
      return
    end
    open(chat.who)
  end)
end

sf.onCommand('add', function() addChat() end)
sf.onCommand('remove', function() removeChat() end)
sf.onCommand('say', function() sayChats() end)

sf.onSettingChange(function() load() end)

load()
syncBindings(true)
