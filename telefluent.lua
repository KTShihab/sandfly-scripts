-- TeleFluent
-- A SandFly script by Shihabudheen K.T.
--
-- WHAT IT DOES
-- TeleFluent is a Telegram client. Inside each message row it shows a few buttons
-- that swipe navigation stops on: Open Voice Transcription, Share, and a button
-- whose description starts with Reply. This script hides all three from swipe
-- navigation and offers them in the Actions menu of the message row instead. The
-- message text and the play action are left exactly as they were.
--
-- It also adds one gesture for the composer: with focus on the record button, a
-- one-finger swipe up starts a voice recording the Telegram way, by holding the
-- button and sliding up to lock it, and a one-finger swipe up during a recording
-- sends it.
--
-- HOW THE RULES WORK
-- Three rules hide the three buttons wherever they appear. A hidden item is still on
-- screen, so a script can still click it.
-- One hook, onActions, runs when SandFly builds the Actions menu for an item. It
-- looks inside that item for each button and adds an entry that clicks the one it
-- found in that same item, so a list of identical rows cannot click the wrong row's
-- button. When a button is not there, no entry is added, so a message with no
-- transcription keeps a short menu.
--
-- HOW THE MESSAGE OPTIONS ENTRIES WORK
-- Every message row offers its own accessibility action, "Message options", which
-- opens a popup window of the client. Each row in that popup is a clickable container
-- holding a text label, such as Forward or Save to Downloads. Forward is added to the
-- Actions menu of a row that has that action, with one more entry chosen by the kind of
-- message the row says it is: Copy text for a text message, Save to Music for a voice
-- or audio message, Save to Gallery for a picture and Save to Downloads for a file.
-- Choosing one performs it, waits for the popup, finds the row whose label is exactly
-- the one asked for, and clicks it. The popup is its own
-- window, which is how a label in it is told apart from a button of the same name
-- inside the message row. When the label is not in the popup, nothing is clicked: it
-- says what the message does offer instead, and closes the popup.
--
-- HOW THE AUDIO PLAYER ENTRIES WORK
-- While a voice message plays, the client shows a player bar apart from the message
-- row, with a speed button named "2X playback" that cycles the speed and a button
-- described "Close audio player". Both are looked for on the screen when the Actions
-- menu is built, so their entries appear only while the player is there, and pressing
-- the speed button is followed by the speed it now shows.
--
-- HOW THE RECORDING STARTS
-- A plain press or click does not start a recording in this client: it wants a hold,
-- and then a slide up to lock it. So the script does not click the record button. It
-- touches the middle of it and slides the finger up, through sf.touch.swipe, exactly
-- as a finger would, which is how the same job is done in the Nekogram script. That
-- needs Android 11 or later.
--
-- HOW SEND IS RECOGNISED
-- The composer always holds a Send button, marked offscreen when it is not in use, so
-- a Send that is offscreen is never pressed. Only a Send that is on screen counts:
-- during a recording that is the Send in the bar at the top, next to Pause and
-- Cancel, and otherwise it is the composer's Send button. When no Send is on screen,
-- the swipe starts a recording instead of sending anything.
--
-- HOW THE GESTURE WORKS
-- SandFly cannot bind a gesture to one item. A gesture belongs to the app, so this
-- command takes the one-finger swipe up in TeleFluent and looks at the focused
-- item when the swipe happens. If focus is on the record area or on the recording
-- bar it acts; for anything else it returns false at once, before reading the
-- screen, and SandFly then does the swipe up it would have done without the script.
--
-- IF SOMETHING DOES NOT WORK
-- Four menu commands test each part on its own:
--   TeleFluent: say what the gesture sees
--   TeleFluent: start recording now
--   TeleFluent: send voice message now
--   TeleFluent: say what Message options offers
-- The last one opens the popup of the focused message and reads out every label in
-- it, then closes it again.
-- If they work and the swipe does not, the swipe is being taken by something else
-- before the script sees it, usually the gesture profile in use; see Gestures >
-- Gesture order.

local manifest = {
  id = 'telefluent-tidy-rows',
  name = 'TeleFluent',
  author = 'Shihabudheen K.T',
  version = '1.9',
  minApiVersion = 6,
  testedApiVersion = 10,
  description = 'Everything this script does for TeleFluent in one place: it hides Open Voice Transcription, Share and Reply inside message rows and offers them in the Actions menu of the message, and a swipe down on the record button starts a voice recording the Telegram way, holding and sliding up, or sends a recording that is under way. It also offers Forward in the Actions menu of a message, with one more entry chosen by the kind of message: Copy text for a text message, Save to Music for a voice or audio message, Save to Gallery for a picture and Save to Downloads for a file, taken from the Message options popup of that message when it is opened, and it offers the speed and close buttons of the audio player in the Actions menu while the player is on screen.',
  apps = { 'com.telefluent.client' },
  permissions = { 'screen', 'actions', 'input', 'speech', 'system' },
  rules = {
    -- Open Voice Transcription, by its visible text and then by its description.
    { match = { text = 'Open Voice Transcription' }, hide = true },
    { match = { contentDescription = 'Open Voice Transcription' }, hide = true },
    -- Share, whose text and description are the same word.
    { match = { text = 'Share', contentDescription = 'Share' }, hide = true },
    -- Reply, which has no text at all: its description starts with the word Reply,
    -- then the sender and the kind of message.
    { match = { matches = '^reply', field = 'description' }, hide = true },
  },
  commands = {
    { id = 'record_or_send', title = 'Record or send voice message', gesture = 'swipeDown' },
    { id = 'say_what_it_sees', title = 'Say what the gesture sees', menu = true },
    { id = 'start_recording', title = 'Start recording now', menu = true },
    { id = 'send_voice', title = 'Send voice message now', menu = true },
    { id = 'list_message_options', title = 'Say what Message options offers', menu = true },
  },
}

-- Each button, tried in turn. The first query that finds something wins.
local TRANSCRIPTION = {
  { text = 'Open Voice Transcription' },
  { contentDescription = 'Open Voice Transcription' },
}

local SHARE = {
  { text = 'Share', contentDescription = 'Share' },
  { text = 'Share' },
  { contentDescription = 'Share' },
}

-- The Reply button has no text. Its description starts with "Reply", then the
-- sender and the kind of message, so it is matched by that start only.
local REPLY = {
  { matches = '^reply', field = 'description' },
  { matches = '^reply' },
}

local RECORD = {
  { contentDescription = 'Record voice message' },
  { text = 'Record voice message' },
}

-- A Send carries the word Send on its own, as the text or as the description. The
-- composer's own button is called "Send. Long press for schedule options", but its
-- text is just Send, so this finds it; whether it may be pressed is decided by
-- whether it is on screen.
local SEND_QUERIES = {
  { matches = '^send$' },
  { matches = '^send voice message$' },
}

-- The bar shown during a recording, next to Pause and Cancel.
local RECORDING_NAMES = { 'pause', 'stop', 'cancel' }

-- A message row has a few items directly in it. A whole chat list has many, so skip
-- it: searching it would take longer than the Actions menu waits for an answer.
local MOST_CHILDREN = 50

local function find_in(item, queries)
  if not item then
    return nil
  end
  for _, query in ipairs(queries) do
    local ok, found = pcall(function()
      return item:find(query)
    end)
    if ok and found then
      return found
    end
  end
  return nil
end

local function find_all(query)
  local ok, list = pcall(function()
    return sf.screen.findAll(query, 50)
  end)
  if ok and list then
    return list
  end
  return {}
end

local function on_screen(item)
  return item ~= nil and item.visible ~= false
end

-- The first item that matches a query and is on screen.
local function first_shown(query)
  for _, item in ipairs(find_all(query)) do
    if on_screen(item) then
      return item
    end
  end
  return nil
end

local function find_shown(queries)
  for _, query in ipairs(queries) do
    local found = first_shown(query)
    if found then
      return found
    end
  end
  return nil
end

-- Clicks the item through its accessibility action, or the nearest item around it
-- that can be clicked.
local function click_item(item)
  if not item then
    return false
  end
  local current = item
  for _ = 1, 4 do
    if not current then
      break
    end
    if current.clickable then
      local ok, done = pcall(function()
        return current:click()
      end)
      if ok and done then
        return true
      end
      break
    end
    local ok, parent = pcall(function()
      return current:parent()
    end)
    if not ok then
      break
    end
    current = parent
  end
  return false
end

local function tap_item(item)
  if not item then
    return false
  end
  local ok, done = pcall(function()
    return item:tap()
  end)
  return ok and done == true
end

-- A button that can be clicked is clicked, as before. The recording bar's Send is a
-- plain view with no click action, so for anything that cannot be clicked the finger
-- comes first, and the nearest clickable item around it is the last resort.
local function press_item(item)
  if not item then
    return false
  end
  if item.clickable then
    local ok, done = pcall(function()
      return item:click()
    end)
    if ok and done then
      return true
    end
    if tap_item(item) then
      return true
    end
    return click_item(item)
  end
  if tap_item(item) then
    return true
  end
  return click_item(item)
end

-- The name SandFly would read for the item: its description, or its text.
local function name_of(item)
  if not item then
    return nil
  end
  local description = item.contentDescription
  if type(description) == 'string' and description ~= '' then
    return description
  end
  local text = item.text
  if type(text) == 'string' and text ~= '' then
    return text
  end
  return nil
end

local function lower(value)
  return string.lower(tostring(value))
end

local function starts_with(item, prefix)
  local name = name_of(item)
  if not name then
    return false
  end
  return string.sub(lower(name), 1, #prefix) == prefix
end

local function named_exactly(item, words)
  local name = name_of(item)
  if not name then
    return false
  end
  name = lower(name)
  for _, word in ipairs(words) do
    if name == word then
      return true
    end
  end
  return false
end

local function is_record_control(item)
  return starts_with(item, 'record')
end

local function is_recording_control(item)
  return named_exactly(item, RECORDING_NAMES) or is_record_control(item)
end

local function around(item, test, levels)
  local current = item
  for _ = 1, levels do
    if not current then
      break
    end
    if test(current) then
      return true
    end
    local ok, parent = pcall(function()
      return current:parent()
    end)
    if not ok then
      break
    end
    current = parent
  end
  return false
end

local function item_center(item)
  local bounds = item and item.bounds
  if not bounds then
    return nil, nil
  end
  return math.floor((bounds.left + bounds.right) / 2), math.floor((bounds.top + bounds.bottom) / 2)
end

local function screen_height()
  local ok, info = pcall(function()
    return sf.device.info()
  end)
  if ok and info and info.screen and info.screen.height then
    return info.screen.height
  end
  return 2000
end

-- A hold on the record button, then a slide up, which is how this client locks a
-- recording. Gives true when the touch was made.
local function hold_and_slide_up(item)
  local cx, cy = item_center(item)
  if not cx then
    return false
  end
  local distance = math.floor(screen_height() * 0.30)
  local target_y = math.max(60, cy - distance)
  local ok, done = pcall(function()
    return sf.touch.swipe(cx, cy, cx, target_y, 800)
  end)
  return ok and done == true
end

local function recording_started()
  local ok, found = pcall(function()
    return sf.screen.waitFor({ matches = '^pause$' }, 1500, 200)
  end)
  if ok and found then
    return true
  end
  for _, name in ipairs(RECORDING_NAMES) do
    local ok_any, any = pcall(function()
      return sf.screen.waitFor({ matches = '^' .. name .. '$' }, 800, 200)
    end)
    if ok_any and any then
      return true
    end
  end
  return false
end

local function start_recording()
  local record = find_shown(RECORD)
  if not record then
    sf.speak('Record button not found', { interrupt = true })
    return false
  end
  if not hold_and_slide_up(record) then
    sf.speak('Could not hold the record button', { interrupt = true })
    return false
  end
  if recording_started() then
    sf.speak('Recording')
  else
    sf.speak('Held the record button. Check whether it is recording.')
  end
  return true
end

local function send_voice()
  local send = find_shown(SEND_QUERIES)
  if not send then
    sf.speak('No Send button on screen', { interrupt = true })
    return false
  end
  if press_item(send) then
    sf.speak('Sent')
    return true
  end
  sf.speak('Send did not answer', { interrupt = true })
  return false
end

local function add_entry(list, title, queries, item)
  local found = find_in(item, queries)
  if not found then
    return
  end
  list[#list + 1] = {
    title = title,
    run = function(row)
      -- Look again in the row now that the menu has closed, and fall back to the
      -- button found when the menu was built.
      local target = find_in(row, queries) or found
      if not press_item(target) then
        sf.speak(title .. ' is not available in this message', { interrupt = true })
      end
    end,
  }
end

-- ===== Message options =====
-- The row's own action that opens the popup, as the screen tree names it:
-- "Message options | Play | Enter selection mode".
local OPTIONS_ACTION = 'message options'

-- Labels that are always in the popup. They are used only to tell that it opened.
local POPUP_MARKERS = { 'Open Profile', 'Forward', 'Pin', 'Report', 'Delete' }

-- The row of a message says what kind it is in its text: a voice message row begins
-- "Voice message", then its length, whether it was played, its size and its time; a
-- file row names the file and its size; a photo row says Photo. That decides which
-- entry the Actions menu gets, so a text message is not offered saves it cannot use.
-- The labels each entry looks for are compared exactly, so nothing near one is ever
-- clicked.
local KIND_ENTRIES = {
  text = { title = 'Copy text', labels = { 'Copy text', 'Copy' } },
  audio = { title = 'Save to Music', labels = { 'Save to Music' } },
  picture = { title = 'Save to Gallery', labels = { 'Save to Gallery' } },
  file = { title = 'Save to Downloads', labels = { 'Save to Downloads' } },
}

-- Labels the popup always has, which are not worth reading back when the one wanted
-- is missing.
local COMMON_LABELS = {
  'open profile', 'reply', 'share', 'forward', 'pin', 'report', 'delete',
  'select', 'edit', 'enter selection mode',
}

local function message_kind(item)
  local text = item and item.text
  if type(text) ~= 'string' or text == '' then
    return nil
  end
  local t = lower(text)
  if string.find(t, 'voice message', 1, true) or string.find(t, 'audio', 1, true)
    or string.find(t, 'music', 1, true) then
    return 'audio'
  end
  if string.find(t, 'photo', 1, true) or string.find(t, 'picture', 1, true)
    or string.find(t, 'image', 1, true) or string.find(t, 'sticker', 1, true) then
    return 'picture'
  end
  local sized = string.find(t, ' kb', 1, true) or string.find(t, ' mb', 1, true)
  if string.find(t, 'file', 1, true) or string.find(t, 'document', 1, true)
    or (sized and string.find(t, '%.%w%w%w')) then
    return 'file'
  end
  return 'text'
end

local function common_label(text)
  local t = lower(text)
  for _, label in ipairs(COMMON_LABELS) do
    if t == label then
      return true
    end
  end
  return false
end

local POPUP_WAIT_MS = 2500
local POPUP_STEP_MS = 100
local POPUP_CLOSE_MS = 1500

-- The label of the row's own action, when it has one, so that it is performed by the
-- name the app gave it rather than by a name of ours.
local function row_action(row, wanted)
  if not row then
    return nil
  end
  local ok, list = pcall(function()
    return row.actions
  end)
  if not ok or type(list) ~= 'table' then
    return nil
  end
  wanted = lower(wanted)
  for _, action in ipairs(list) do
    local label = action and action.label
    if type(label) == 'string' and lower(label) == wanted then
      return label
    end
  end
  return nil
end

local function has_message_options(row)
  return row_action(row, OPTIONS_ACTION) ~= nil
end

-- Searches the windows other than the row's own. The popup is a window of its own, so
-- a label found this way is in the popup and not in the message row or another row.
local function popup_windows(row)
  local list = {}
  local ok, windows = pcall(function()
    return sf.screen.windows()
  end)
  if not ok or type(windows) ~= 'table' then
    return list
  end
  for _, window in ipairs(windows) do
    if window and window.root and window.id ~= row.windowId then
      list[#list + 1] = window
    end
  end
  return list
end

local function inside(item, ancestor, levels)
  local current = item
  for _ = 1, levels do
    if not current then
      return false
    end
    if current == ancestor then
      return true
    end
    current = current:parent()
  end
  return false
end

local function find_popup_item(row, query)
  for _, window in ipairs(popup_windows(row)) do
    local ok, found = pcall(function()
      return window.root:find(query)
    end)
    if ok and found then
      return found
    end
  end
  -- The popup is usually the active window, so this is a second way to the same item.
  -- A label that is not inside the row itself counts too, in case the popup is drawn
  -- in the window of the chat rather than in a window of its own.
  local ok, found = pcall(function()
    return sf.screen.find(query)
  end)
  if ok and found and (found.windowId ~= row.windowId or not inside(found, row, 12)) then
    return found
  end
  return nil
end

local function popup_open(row)
  for _, label in ipairs(POPUP_MARKERS) do
    if find_popup_item(row, { text = label }) then
      return true
    end
  end
  return false
end

local function wait_for_popup(row, timeout)
  local waited = 0
  while waited < timeout do
    if popup_open(row) then
      return true
    end
    sf.sleep(POPUP_STEP_MS)
    waited = waited + POPUP_STEP_MS
  end
  return popup_open(row)
end

local function wait_for_popup_gone(row, timeout)
  local waited = 0
  while waited < timeout do
    if not popup_open(row) then
      return true
    end
    sf.sleep(POPUP_STEP_MS)
    waited = waited + POPUP_STEP_MS
  end
  return not popup_open(row)
end

-- Every label in the popup, in reading order, once each. The reaction rows hold only
-- an emoji, so texts shorter than three characters are left out.
local function popup_labels(row)
  local labels = {}
  local seen = {}
  for _, window in ipairs(popup_windows(row)) do
    local ok, list = pcall(function()
      return window.root:findAll({ matches = '%w' }, 60)
    end)
    if ok and type(list) == 'table' then
      for _, item in ipairs(list) do
        local text = item.text
        if type(text) == 'string' and #text >= 3 and not seen[text] then
          seen[text] = true
          labels[#labels + 1] = text
        end
      end
    end
  end
  return labels
end

-- Closes the popup without choosing anything in it. Back is the last resort, so it is
-- only pressed once the popup is still there.
local function close_popup(row)
  if not popup_open(row) then
    return true
  end
  for _, window in ipairs(popup_windows(row)) do
    local ok, done = pcall(function()
      return window.root:perform('dismiss')
    end)
    if ok and done and wait_for_popup_gone(row, 600) then
      return true
    end
  end
  if popup_open(row) then
    pcall(function()
      sf.system.back()
    end)
  end
  return wait_for_popup_gone(row, POPUP_CLOSE_MS)
end

-- Clicks the row of the popup that holds the label: the label itself is a plain text,
-- so the nearest clickable item around it is the one that answers.
local function activate_in_popup(item)
  if not item then
    return false
  end
  if click_item(item) then
    return true
  end
  return press_item(item)
end

local function choose_message_option(row, title, labels)
  if not row then
    sf.speak('Nothing focused to read Message options from', { interrupt = true })
    return
  end
  local action = row_action(row, OPTIONS_ACTION)
  if not action then
    sf.speak('This item has no Message options', { interrupt = true })
    return
  end
  local ok, opened = pcall(function()
    return row:perform(action)
  end)
  if not ok or opened ~= true then
    sf.speak('Could not open Message options', { interrupt = true })
    return
  end
  if not wait_for_popup(row, POPUP_WAIT_MS) then
    sf.speak('Message options did not open', { interrupt = true })
    return
  end

  -- The labels are tried in order, the exact text each time.
  local target = nil
  for _, label in ipairs(labels) do
    target = find_popup_item(row, { text = label })
    if target then
      break
    end
  end
  if not target then
    -- Say what this message does offer, and touch nothing.
    local others = {}
    for _, text in ipairs(popup_labels(row)) do
      local wanted = false
      for _, label in ipairs(labels) do
        if lower(text) == lower(label) then
          wanted = true
        end
      end
      if not wanted and not common_label(text) then
        others[#others + 1] = text
      end
    end
    local said = 'No ' .. title .. ' in this message'
    if #others > 0 then
      said = said .. '. It offers ' .. table.concat(others, ', ')
    end
    sf.speak(said, { interrupt = true })
    close_popup(row)
    return
  end

  if not activate_in_popup(target) then
    sf.speak(title .. ' did not answer', { interrupt = true })
    close_popup(row)
    return
  end

  if wait_for_popup_gone(row, POPUP_CLOSE_MS) then
    sf.speak(title .. ' selected')
  else
    sf.speak(title .. ' did not respond', { interrupt = true })
    close_popup(row)
  end
end

-- ===== Audio player =====
-- While a voice message plays, the client shows a player bar with a speed button whose
-- text and description are "2X playback", and a close button described "Close audio
-- player". They are not inside the message row, so they are looked for on the screen,
-- and an entry is offered only while one is there.
local PLAYER_ENTRIES = {
  {
    title = 'Change playback speed',
    queries = { { text = '2X playback' }, { contentDescription = '2X playback' } },
  },
  {
    title = 'Close audio player',
    queries = { { contentDescription = 'Close audio player' }, { text = 'Close audio player' } },
  },
}

local function find_player_control(queries)
  for _, query in ipairs(queries) do
    local ok, found = pcall(function()
      return sf.screen.find(query)
    end)
    if ok and found and found.visible ~= false then
      return found
    end
  end
  return nil
end

local function press_player_control(title, queries)
  local target = find_player_control(queries)
  if not target then
    sf.speak(title .. ' is not on screen', { interrupt = true })
    return
  end
  if not press_item(target) then
    sf.speak(title .. ' did not answer', { interrupt = true })
    return
  end
  -- The speed button names the speed it is on, so say what it says now.
  sf.sleep(400)
  local after = find_player_control(queries)
  if after and name_of(after) then
    sf.speak(title .. ': now ' .. name_of(after))
  else
    sf.speak(title .. ' pressed')
  end
end

sf.onActions(function(item)
  if not item then
    return nil
  end
  if (item.childCount or 0) > MOST_CHILDREN then
    return nil
  end
  local list = {}
  add_entry(list, 'Open voice transcription', TRANSCRIPTION, item)
  add_entry(list, 'Share', SHARE, item)
  add_entry(list, 'Reply', REPLY, item)
  -- Forward and the three Save entries are offered only on an item that has Message
  -- options, since that is what opens the popup they work in. Which of them the popup
  -- really holds is decided when one is chosen, because the popup differs from message
  -- to message: a voice message offers Save to Music, a picture Save to Gallery.
  if has_message_options(item) then
    -- Forward is in the popup of every kind of message.
    list[#list + 1] = {
      title = 'Forward',
      run = function(row)
        choose_message_option(row or item, 'Forward', { 'Forward' })
      end,
    }
    -- One entry more, chosen by the kind of message the row says it is.
    local entry = KIND_ENTRIES[message_kind(item) or '']
    if entry then
      local title = entry.title
      local labels = entry.labels
      list[#list + 1] = {
        title = title,
        run = function(row)
          choose_message_option(row or item, title, labels)
        end,
      }
    end
  end
  -- The audio player's speed and close buttons, offered only while they are on screen.
  for _, entry in ipairs(PLAYER_ENTRIES) do
    if find_player_control(entry.queries) then
      local title = entry.title
      local queries = entry.queries
      list[#list + 1] = {
        title = title,
        run = function()
          press_player_control(title, queries)
        end,
      }
    end
  end
  if #list == 0 then
    return nil
  end
  return list
end)

local function focused_item(event)
  local node = event and event.node
  if node then
    return node
  end
  local ok, item = pcall(function()
    return sf.screen.focused()
  end)
  if ok then
    return item
  end
  return nil
end

sf.onCommand('record_or_send', function(event)
  local node = focused_item(event)
  if not node then
    -- No focused item to go by, so leave the swipe alone.
    return false
  end

  -- Answer at once for every other swipe: the screen is not read unless the focus
  -- is on the record area or on the recording bar, so normal navigation keeps its
  -- speed.
  local on_record = around(node, is_record_control, 3)
  local on_bar = around(node, function(item)
    return named_exactly(item, RECORDING_NAMES)
  end, 2)
  if not (on_record or on_bar) then
    return false
  end

  -- Only a Send that is on screen may be pressed. An offscreen one is the composer's
  -- button, which is there all the time and sends nothing.
  local send = find_shown(SEND_QUERIES)
  if send then
    if press_item(send) then
      sf.speak('Sent')
    else
      sf.speak('Send did not answer', { interrupt = true })
    end
    return
  end

  if on_record then
    start_recording()
    return
  end

  -- Focus was on the recording bar but nothing can be sent: leave the swipe alone.
  return false
end)

sf.onCommand('say_what_it_sees', function(event)
  local node = focused_item(event)
  local parts = {}

  -- 1. What the focused item is called.
  local name = name_of(node)
  if node then
    parts[#parts + 1] = 'Focus: ' .. (name or 'an item with no name')
  else
    parts[#parts + 1] = 'Focus: nothing'
  end

  -- 2. Whether a record button was found.
  local record = find_shown(RECORD)
  if record then
    parts[#parts + 1] = 'Record button found on screen: ' .. (name_of(record) or 'no name')
  else
    parts[#parts + 1] = 'No record button on screen'
  end

  -- 3. Whether a Send was found, and whether it is on screen or offscreen.
  local send = find_shown(SEND_QUERIES)
  if send then
    parts[#parts + 1] = 'Send found on screen: ' .. (name_of(send) or 'no name')
  else
    local offscreen = nil
    for _, query in ipairs(SEND_QUERIES) do
      for _, item in ipairs(find_all(query)) do
        offscreen = offscreen or item
      end
    end
    if offscreen then
      parts[#parts + 1] = 'Send found but offscreen: ' .. (name_of(offscreen) or 'no name')
    else
      parts[#parts + 1] = 'No Send found'
    end
  end

  -- 4. What it is about to do.
  if send then
    parts[#parts + 1] = 'Would press Send'
  elseif around(node, is_record_control, 3) then
    parts[#parts + 1] = 'Would hold the record button'
  else
    parts[#parts + 1] = 'Would pass the swipe on'
  end

  if event and event.via then
    parts[#parts + 1] = 'Run from ' .. tostring(event.via)
  end
  sf.speak(table.concat(parts, '. '))
end)

sf.onCommand('start_recording', function()
  start_recording()
end)

sf.onCommand('send_voice', function()
  send_voice()
end)

-- Reads out every label in the Message options popup of the focused message, so that a
-- missing or renamed option can be seen without guessing.
sf.onCommand('list_message_options', function(event)
  local row = focused_item(event)
  if not row then
    sf.speak('Nothing is focused', { interrupt = true })
    return
  end
  local action = row_action(row, OPTIONS_ACTION)
  if not action then
    sf.speak('This item has no Message options', { interrupt = true })
    return
  end
  local ok, opened = pcall(function()
    return row:perform(action)
  end)
  if not ok or opened ~= true or not wait_for_popup(row, POPUP_WAIT_MS) then
    sf.speak('Message options did not open', { interrupt = true })
    return
  end
  local labels = popup_labels(row)
  close_popup(row)
  if #labels == 0 then
    sf.speak('The Message options popup has no labels', { interrupt = true })
    return
  end
  sf.speak('Message options: ' .. table.concat(labels, ', '))
end)
