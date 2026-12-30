local manifest = {
  id = 'kts-whatsapp-complete-suite',
  name = 'KTS WhatsApp Complete Suite',
  version = '7.3',
  author = 'Shihabudheen K.T',
  minApiVersion = 8,
  testedApiVersion = 10,
  description = 'Makes WhatsApp and WhatsApp Business work with a screen reader. A message reads as one item, the buttons inside it move to its Actions menu, long messages expand, and delivery and played statuses are read once instead of again and again. Voice and audio messages have reading controls and playback commands of their own, and a voice message can be recorded, previewed and sent from a gesture.\n\nFeatures:\n- Buttons inside messages in the Actions menu, with grouping and hiding\n- Read more, expanded one step at a time\n- Message, chat and audio reading controls\n- Delivery and played statuses read once\n- Voice and audio playback: play, speed, seek, next and previous\n- Record, preview, send or discard a voice message\n- Clear chat, view contact, share, reply, forward, message info\n- Share a message to Gemini',
  apps = { 'com.whatsapp', 'com.whatsapp.w4b' },
  permissions = { 'screen', 'actions', 'speech', 'input', 'dialogs', 'system' },
  settings = {
    { key = 'hideMessageElements', type = 'switch', title = 'Hide buttons inside messages (Play, links, etc.)', default = true },
    { key = 'expandLong', type = 'switch', title = 'Expand long messages', default = true },
    { key = 'autoExpandIncoming', type = 'switch', title = 'Auto-expand Read more on incoming messages', default = true },
    { key = 'autoPlayOnSkip', type = 'switch', title = 'Auto-play voice/audio when skipping while playing', default = true },
    { key = 'showAudioControl', type = 'switch', title = 'Enable Audio controls reading control', default = true },
    { key = 'showMessageControl', type = 'switch', title = 'Enable Message actions reading control', default = true },
    { key = 'showChatControl', type = 'switch', title = 'Enable Chat actions reading control', default = true },
    { key = 'mirrorInActions', type = 'switch', title = 'Also show custom actions in default Actions menu', default = false },
  },
  navigation = {
    {
      title = 'Voice & audio messages',
      match = { parentId = 'list', has = { className = 'SeekBar' } },
    },
  },
  readingControls = {
    { id = 'wa_message', title = 'Message actions' },
    { id = 'wa_audio', title = 'Audio controls' },
    { id = 'wa_chat', title = 'Chat actions' },
  },
  commands = {
    { id = 'waCustomizeActions', title = 'WhatsApp: Customize reading controls & actions' },
    { id = 'waToggleHideMessageElements', title = 'WhatsApp: Toggle hide/show buttons inside messages' },
    { id = 'waToggleAutoPlayOnSkip', title = 'WhatsApp: Toggle auto-play voice/audio on swipe' },
    { id = 'waNextAudioPlay', title = 'WhatsApp: Next voice/audio & play' },
    { id = 'waPrevAudioPlay', title = 'WhatsApp: Previous voice/audio & play' },
    { id = 'waClearChat', title = 'WhatsApp: Clear chat' },
    { id = 'waClearChatDirect', title = 'WhatsApp: Clear chat without ask' },
    { id = 'waRecordLock', title = 'WhatsApp: Start voice recording' },
    { id = 'waTogglePauseResume', title = 'WhatsApp: Pause or resume recording' },
    { id = 'waPause', title = 'WhatsApp: Pause recording' },
    { id = 'waResume', title = 'WhatsApp: Resume recording' },
    { id = 'waPreview', title = 'WhatsApp: Preview voice message' },
    { id = 'waSend', title = 'WhatsApp: Send voice message' },
    { id = 'waDiscard', title = 'WhatsApp: Discard voice message' },
    { id = 'waViewContact', title = 'WhatsApp: View contact' },
    { id = 'waStartSelection', title = 'WhatsApp: Start selection mode' },
    { id = 'waShare', title = 'WhatsApp: Share message' },
    { id = 'waShareGemini', title = 'WhatsApp: Share message to Gemini' },
    { id = 'waReply', title = 'WhatsApp: Reply to message' },
    { id = 'waForward', title = 'WhatsApp: Forward message' },
    { id = 'waMessageInfo', title = 'WhatsApp: Message info' },
    { id = 'waSeekForward', title = 'WhatsApp: Audio seek forward (+10%)' },
    { id = 'waSeekBackward', title = 'WhatsApp: Audio seek rewind (-10%)' },
    { id = 'waSeekPosition', title = 'WhatsApp: Audio seek to position / %' },
    { id = 'waAudioSpeed', title = 'WhatsApp: Audio playback speed (1x / 1.5x / 2x)' },
  },
  rules = {
    -- Direct double-tap activation and live progress silencing for Voice & Audio messages
    { id = 'conversation_row_voice_note', activate = { id = 'control_btn' }, silence = 'all', activity = 'Conversation' },
    { id = 'conversation_row_audio', activate = { id = 'control_btn' }, silence = 'all', activity = 'Conversation' },
    { id = 'conversation_row_video', activate = { id = 'control_btn' }, activity = 'Conversation' },
    { id = 'conversation_row_gif', activate = { id = 'control_btn' }, activity = 'Conversation' },
    { id = 'conversation_row_image', activate = { id = 'image' }, activity = 'Conversation' },
    { id = 'conversation_row_document', activate = { id = 'content' }, activity = 'Conversation' },

    -- Fallback silencing for any row containing an audio seekbar or progress bar
    { match = { parentId = 'list', has = { id = 'audio_seekbar' } }, silence = 'all', activity = 'Conversation' },
    { match = { parentId = 'list', has = { className = 'SeekBar' } }, silence = 'all', activity = 'Conversation' },
    { match = { parentId = 'list', has = { className = 'ProgressBar' } }, silence = 'all', activity = 'Conversation' },

    -- Keep live progress updates silenced even when inner message elements are shown
    { id = 'audio_seekbar', silence = 'all', activity = 'Conversation' },
    { match = { className = 'SeekBar', inside = { parentId = 'list', className = 'ViewGroup' } }, silence = 'all', activity = 'Conversation' },
    { match = { className = 'ProgressBar', inside = { parentId = 'list', className = 'ViewGroup' } }, silence = 'all', activity = 'Conversation' },
    { match = { id = 'description', inside = { parentId = 'list', className = 'ViewGroup' } }, silence = 'all', activity = 'Conversation' },

    { match = { id = 'contact_selector', parentId = 'contact_row_container' }, hide = 'all', activity = 'HomeActivity' },
    { match = { id = 'contact_photo', parentId = 'contact_row_container' }, hide = true, activity = 'HomeActivity' },
  },
}

local tr = sf._ or function(s) return s end

-- Module namespaces (keeps top-level Lua local count well below 200)
local C = {
  MAX_ROW_ITEMS = 200,
  MAX_BUTTONS = 40,
  MAX_OPTIONS = 20,
  MAX_REACTIONS = 8,
  MAX_NOTICES = 5,
  LABEL_DEPTH = 6,
  MAX_BUBBLE_ITEMS = 60,
  MAX_BUBBLE_TEXTS = 6,
  MAX_SCAN_ITEMS = 400,
  MAX_CHAT_ITEMS = 20,
  MAX_AUDIO_SCROLL_PAGES = 8,
  RECORD_MUTE_MS = 4000,
  POLL_INTERVAL_MS = 40,
  ACTION_CLICK = 16,
  CONFIG_STORAGE_KEY = 'kts_wa_controls_config_v2',

  ID = {
    chatRow = 'contact_row_container',
    messageList = 'list',
    messageBubble = 'main_layout',
    voiceButton = 'voice_note_btn',
    pauseResumeButton = 'voice_note_draft_stop_btn_v2',
    previewPlayButton = 'voice_note_draft_playback_btn_v2',
    sendDraftButton = 'draft_send_v2',
    discardDraftButton = 'voice_note_cancel_btn_v2',
    actionModeBar = 'action_mode_bar',
    moreOptions = 'menuitem_overflow',
    shareMenuItem = 'message_selection_action_share',
    forwardMenuItem = 'menuitem_forward',
    popupItemTitle = 'title',
  },

  INFO_IDS = { 'menuitem_message_details', 'message_selection_action_info', 'info' },
  FORWARD_IDS = { 'menuitem_forward', 'message_selection_action_forward', 'forward' },
  SPEED_IDS = { 'playback_speed_btn', 'speed_btn', 'fast_playback_btn', 'voice_note_speed_btn' },

  GEMINI_LABELS = { 'Gemini', 'Google Gemini' },
  SHARE_LABELS = { 'Share' },
  REPLY_LABELS = { 'Reply' },
  FORWARD_LABELS = { 'Forward' },
  INFO_LABELS = { 'Info', 'Message info' },
  MORE_LABELS = { 'More' },
  CLEAR_CHAT_LABELS = { 'Clear chat' },
  VIEW_CONTACT_LABELS = { 'View contact', 'Contact info', 'Group info' },
  VIEW_CONTACT_PATTERNS = { 'view contact', 'contact info', 'view profile' },

  SHAREABLE_ROW_IDS = {
    conversation_row_voice_note = true,
    conversation_row_audio = true,
    conversation_row_image = true,
    conversation_row_video = true,
    conversation_row_gif = true,
    conversation_row_document = true,
    conversation_row_album = true,
    conversation_row_sticker = true,
    conversation_row_contact = true,
    conversation_row_location = true,
    conversation_row_ptt = true,
  },

  SKIP_IDS = {
    date = true,
    date_wrapper = true,
    status = true,
    name_in_group_tv = true,
    secondary_name_in_group_tv = true,
    conversation_row_date_divider = true,
    group_profile_initials = true,
  },

  STATUS_WORDS = {
    delivered = true,
    played = true,
    read = true,
    seen = true,
    sent = true,
    sending = true,
    waiting = true,
  },

  SKIPPED_BUTTONS = {
    name_in_group = true,
    contact_photo_view = true,
    group_profile_initials = true,
    group_profile_pic = true,
    url_layout = true,
    poll_option_vote_checkbox = true,
    info = true,
    main_layout = true,
    message_text = true,
    caption = true,
    date = true,
    date_wrapper = true,
    status = true,
    audio_seekbar = true,
  },

  DIVIDER_ROW_IDS = {
    conversation_row_date_divider = true,
    conversation_row_divider = true,
  },

  CONVERSATION_ANCHOR_IDS = {
    entry = true,
    voice_note_btn = true,
    send = true,
    conversation_contact_name = true,
    conversation_contact_status = true,
    input_attach_button = true,
    camera_btn = true,
    emoji_picker_btn = true,
  },
}

local function getSettingBool(key, defaultVal)
  if not sf.settings or type(sf.settings.get) ~= 'function' then
    return defaultVal
  end
  local val = sf.settings.get(key)
  if val == nil then return defaultVal end
  return val == true
end

local S = {
  chats = {},
  focusCount = 0,
  suppressUntil = 0,
  voiceBtnWasLastFocused = false,
  focusedIsAudioRow = false,
  lastManualSeekTime = 0,
  unmuteTimer = nil,
  cachedRecordMethod = nil,
  cachedSelectMethod = nil,
  currentAudioPercent = 0,
  cachedAudioBounds = nil,
  cachedAudioTime = 0,
  lastSkippedAudioSig = nil,
  lastSkippedAudioTime = 0,
  dynamicHideRuleIds = {},

  hideMessageElements = getSettingBool('hideMessageElements', true),
  expandLong = getSettingBool('expandLong', true),
  autoPlayOnSkip = getSettingBool('autoPlayOnSkip', true),
  showAudioControl = getSettingBool('showAudioControl', true),
  showMessageControl = getSettingBool('showMessageControl', true),
  showChatControl = getSettingBool('showChatControl', true),
  mirrorInActions = getSettingBool('mirrorInActions', false),
}

local U = {}
local CFG = { config = nil }
local CHAT = {}
local AUDIO = {}
local READ = {}
local RM = {
  autoIncoming = getSettingBool('autoExpandIncoming', true),
  isExpanding = false,
  expandingUntil = 0,
  expandingPrefix = '',
  jobId = 0,
  maxExpansions = 12,
  maxStagesPerChunk = 5,
  bgTried = {},
  bgCleanAt = 0,
  lastBgCheck = 0,
  bgThrottleMs = 1200,
  bgMaxBudgetMs = 250,
}
local REC = {}
local MSG = {}
local CTRL = {}

-- ============================================================================
-- Dynamic Grouping & Hide/Show Rules for Inner Message Elements
-- ============================================================================

function U.applyMessageElementRules()
  if not sf.rules then return end

  for _, ruleId in ipairs(S.dynamicHideRuleIds) do
    if type(sf.rules.remove) == 'function' then
      pcall(function() sf.rules.remove(ruleId) end)
    end
  end
  S.dynamicHideRuleIds = {}

  if not S.hideMessageElements or type(sf.rules.add) ~= 'function' then
    return
  end

  local hideRules = {
    {
      match = { parentId = 'list', className = 'ViewGroup' },
      group = true,
      activity = 'Conversation',
    },
    {
      match = { clickable = true, inside = { parentId = 'list', className = 'ViewGroup' } },
      hide = 'all',
      activity = 'Conversation',
    },
    {
      id = 'audio_seekbar',
      hide = true,
      silence = 'all',
      activity = 'Conversation',
    },
    {
      match = { className = 'SeekBar', inside = { parentId = 'list', className = 'ViewGroup' } },
      hide = true,
      silence = 'all',
      activity = 'Conversation',
    },
    {
      match = { className = 'ProgressBar', inside = { parentId = 'list', className = 'ViewGroup' } },
      hide = true,
      silence = 'all',
      activity = 'Conversation',
    },
  }

  for _, rule in ipairs(hideRules) do
    local ok, ruleId = pcall(function() return sf.rules.add(rule) end)
    if ok and ruleId then
      S.dynamicHideRuleIds[#S.dynamicHideRuleIds + 1] = ruleId
    end
  end
end

U.applyMessageElementRules()

-- ============================================================================
-- Common Utility, Speech & Screen Helpers (U)
-- ============================================================================

function U.logDebug(msg)
  if type(sf.log) == 'function' then
    pcall(function() sf.log('[KTS-WA] ' .. tostring(msg)) end)
  end
end

function U.present(text)
  if text ~= nil and text ~= '' then
    return text
  end
end

function U.join(parts, separator)
  local kept = {}
  for i = 1, parts.n or #parts do
    local part = parts[i]
    if part and part ~= '' then
      kept[#kept + 1] = part
    end
  end
  return table.concat(kept, separator)
end

function U.shortId(item)
  return string.match(item and item.id or '', '[^/]*$')
end

function U.isMessageRowId(sid)
  if not sid or sid == '' then return false end
  if C.DIVIDER_ROW_IDS[sid] then return false end
  return sid:sub(1, 17) == 'conversation_row_'
end

function U.isVoiceOrAudioRow(node)
  if not node then return false end
  local sid = U.shortId(node)
  return sid == 'conversation_row_voice_note' or sid == 'conversation_row_audio'
end

function U.trim(text)
  return (string.match(text or '', '^%s*(.-)%s*$'))
end

function U.clean(text)
  text = (text or ''):gsub('\226\128[\139-\143\170-\174]', '')
  text = text:gsub('\226\129[\166-\169]', '')
  text = text:gsub('\226\128\175', ' ')
  text = text:gsub('\194\160', ' ')
  text = text:match('^%s*(.-)%s*$')
  text = text:gsub('^~%s*', '')
  return (text:match('^%s*(.-)%s*$'))
end

function U.normalizeSegmentKey(seg)
  local s = string.lower(U.clean(seg or ''))
  s = s:gsub('[%.!%?]+$', '')
  return U.trim(s)
end

function U.dedupeSpokenText(text, isPlainTextMessage)
  if type(text) ~= 'string' or text == '' then
    return text
  end

  local cleaned = U.clean(text)

  cleaned = cleaned:gsub('(%a+)%s+(%a+)', function(a, b)
    local la = string.lower(a)
    if la == string.lower(b) and C.STATUS_WORDS[la] then
      return a
    end
    return a .. ' ' .. b
  end)

  local rawParts = {}
  local pos = 1
  while true do
    local comma = string.find(cleaned, ',', pos, true)
    if not comma then
      rawParts[#rawParts + 1] = U.trim(cleaned:sub(pos))
      break
    end
    rawParts[#rawParts + 1] = U.trim(cleaned:sub(pos, comma - 1))
    pos = comma + 1
  end

  local kept = {}
  local prevKey = nil
  for _, seg in ipairs(rawParts) do
    if seg ~= '' then
      local key = U.normalizeSegmentKey(seg)
      if key ~= '' and key ~= prevKey then
        kept[#kept + 1] = seg
        prevKey = key
      end
    end
  end

  if not isPlainTextMessage and #kept >= 3 then
    local lastKey = U.normalizeSegmentKey(kept[#kept])
    if C.STATUS_WORDS[lastKey] then
      local startIdx = math.max(1, #kept - 3)
      for i = #kept - 1, startIdx, -1 do
        if U.normalizeSegmentKey(kept[i]) == lastKey then
          table.remove(kept, #kept)
          break
        end
      end
    end
  end

  return table.concat(kept, ', ')
end

function U.isLiveAudioProgressSpeech(text)
  if not S.focusedIsAudioRow or type(text) ~= 'string' then
    return false
  end
  if (sf.clock() - S.lastManualSeekTime) < 1500 then
    return false
  end

  local l = string.lower(U.clean(text))
  if l == '' then return false end

  if string.find(l, '^%d+%%$')
    or string.find(l, '^%d+%%[,%s]+progress')
    or string.find(l, '^%d+%%[,%s]+seek')
    or string.find(l, '^%d+%%[,%s]+slider')
    or string.find(l, '^%d+%s*percent')
    or string.find(l, '^progress%s*bar')
    or string.find(l, '^seek%s*control')
    or string.find(l, '^slider[,%s]*%d+') then
    return true
  end

  if string.find(l, '^%d%d?:%d%d$')
    or string.find(l, '^%d%d?:%d%d:%d%d$')
    or string.find(l, '^audio message,.*elapsed')
    or string.find(l, '^voice message,.*elapsed')
    or string.find(l, '^%d+%s+seconds?%s+elapsed$')
    or string.find(l, '^%d+%s+minutes?.*elapsed$') then
    return true
  end

  return false
end

function U.itemLabel(item)
  if not item then return '' end
  local desc = U.trim(item.contentDescription)
  if desc ~= '' then return desc end
  local txt = U.trim(item.text)
  if txt ~= '' then return txt end
  local okC, children = pcall(function() return item:children() end)
  if okC and type(children) == 'table' then
    for _, child in ipairs(children) do
      local cDesc = U.trim(child.contentDescription)
      if cDesc ~= '' then return cDesc end
      local cTxt = U.trim(child.text)
      if cTxt ~= '' then return cTxt end
    end
  end
  return ''
end

function U.sameBounds(a, b)
  if not a or not b or type(a.bounds) ~= 'table' or type(b.bounds) ~= 'table' then
    return false
  end
  local ab, bb = a.bounds, b.bounds
  return ab.left == bb.left and ab.top == bb.top and ab.right == bb.right and ab.bottom == bb.bottom
end

function U.stopSpeechNow()
  if sf.speech and type(sf.speech.stop) == 'function' then
    pcall(function() sf.speech.stop() end)
  end
end

function U.callFeedbackMute(ms)
  if not sf.feedback or type(sf.feedback.mute) ~= 'function' then
    return
  end
  local ok = pcall(function() sf.feedback.mute({ speech = true, sounds = true, vibration = false }, ms or C.RECORD_MUTE_MS) end)
  if ok then return end
  pcall(function() sf.feedback.mute({ speech = true, sounds = true }, ms or C.RECORD_MUTE_MS) end)
end

function U.unmuteFeedback()
  S.suppressUntil = 0
  if S.unmuteTimer and type(sf.clearTimer) == 'function' then
    pcall(function() sf.clearTimer(S.unmuteTimer) end)
    S.unmuteTimer = nil
  end
  if sf.feedback and type(sf.feedback.unmute) == 'function' then
    pcall(function() sf.feedback.unmute() end)
  end
end

function U.muteForRecording(durationMs)
  local ms = durationMs or C.RECORD_MUTE_MS
  S.suppressUntil = sf.clock() + ms

  if S.unmuteTimer and type(sf.clearTimer) == 'function' then
    pcall(function() sf.clearTimer(S.unmuteTimer) end)
    S.unmuteTimer = nil
  end

  U.callFeedbackMute(ms)
  U.stopSpeechNow()

  if type(sf.setTimeout) == 'function' then
    S.unmuteTimer = sf.setTimeout(function()
      S.unmuteTimer = nil
      if sf.clock() >= S.suppressUntil then
        U.unmuteFeedback()
      end
    end, ms + 50)
  end
end

function U.say(text)
  if text and text ~= '' then
    U.unmuteFeedback()
    sf.speak(text, { interrupt = true })
  end
end

function U.toggleAutoPlayOnSkip()
  local nextVal = not S.autoPlayOnSkip
  S.autoPlayOnSkip = nextVal
  if sf.settings and type(sf.settings.set) == 'function' then
    pcall(function() sf.settings.set('autoPlayOnSkip', nextVal) end)
  end
  U.say(nextVal and 'Auto-play voice on swipe: On' or 'Auto-play voice on swipe: Off')
end

function U.toggleHideMessageElements()
  local nextVal = not S.hideMessageElements
  S.hideMessageElements = nextVal
  if sf.settings and type(sf.settings.set) == 'function' then
    pcall(function() sf.settings.set('hideMessageElements', nextVal) end)
  end
  U.applyMessageElementRules()
  U.say(nextVal and 'Buttons inside messages hidden' or 'Buttons inside messages shown')
end

function U.safeFind(root, query)
  if not root then return nil end
  if root == sf.screen then
    local ok, res = pcall(function() return sf.screen.find(query) end)
    return ok and res or nil
  end
  local ok, res = pcall(function() return root:find(query) end)
  if ok then return res end
  ok, res = pcall(function() return root.find(query) end)
  return ok and res or nil
end

function U.safeFindAll(root, query, limit)
  if not root then return nil end
  if root == sf.screen then
    local ok, res = pcall(function() return sf.screen.findAll(query, limit) end)
    return ok and res or nil
  end
  local ok, res = pcall(function() return root:findAll(query, limit) end)
  if ok then return res end
  ok, res = pcall(function() return root.findAll(query, limit) end)
  return ok and res or nil
end

function U.findInActiveWindow(id, allowOffscreen)
  local item = U.safeFind(sf.screen, { id = id })
  if item and (allowOffscreen or item.visible) then return item end
  return nil
end

function U.getWindows()
  if not sf.screen or type(sf.screen.windows) ~= 'function' then
    return {}
  end
  local ok, wins = pcall(function() return sf.screen.windows() end)
  if ok and type(wins) == 'table' then
    return wins
  end
  return {}
end

function U.windowRoot(win)
  if not win then return nil end
  if type(win.find) == 'function' then return win end
  local okRoot, r = pcall(function() return win.root end)
  if okRoot and r then
    if type(r) == 'function' then
      local okCall, rootNode = pcall(function() return win:root() end)
      if okCall and rootNode then return rootNode end
    else
      return r
    end
  end
  return nil
end

function U.findAcrossWindows(id, allowOffscreen)
  local item = U.findInActiveWindow(id, allowOffscreen)
  if item then return item end

  for _, win in ipairs(U.getWindows()) do
    local root = U.windowRoot(win)
    if root then
      local found = U.safeFind(root, { id = id })
      if found and (allowOffscreen or found.visible) then
        return found
      end
    end
  end
  return nil
end

function U.waitFor(findFn, timeoutMs, stepMs)
  local deadline = sf.clock() + (timeoutMs or 1000)
  local interval = stepMs or C.POLL_INTERVAL_MS
  repeat
    local item = findFn()
    if item then return item end
    sf.sleep(interval)
  until sf.clock() >= deadline
  return nil
end

function U.getBoundsCenter(item)
  if not item then return nil, nil end
  local b = item.bounds
  if type(b) ~= 'table' then return nil, nil end

  if type(b.centerX) == 'number' and type(b.centerY) == 'number' then
    return math.floor(b.centerX), math.floor(b.centerY)
  end
  if type(b.left) == 'number' and type(b.right) == 'number' and type(b.top) == 'number' and type(b.bottom) == 'number' then
    return math.floor((b.left + b.right) / 2), math.floor((b.top + b.bottom) / 2)
  end
  if type(b.x) == 'number' and type(b.y) == 'number' and type(b.width) == 'number' and type(b.height) == 'number' then
    return math.floor(b.x + b.width / 2), math.floor(b.y + b.height / 2)
  end
  return nil, nil
end

function U.clickableOrSelf(item)
  local node = item
  for _ = 1, 5 do
    if not node then break end
    if node.clickable then return node end
    local okP, parent = pcall(function() return node:parent() end)
    if not okP then break end
    node = parent
  end
  return item
end

function U.matchLabelsInList(items, labels, exactOnly, allowOffscreen)
  if type(items) ~= 'table' then return nil end
  for _, wanted in ipairs(labels) do
    local wantedLower = string.lower(wanted)
    for _, item in ipairs(items) do
      if item and (allowOffscreen or item.visible) then
        local text = string.lower(U.itemLabel(item))
        if text ~= '' then
          if text == wantedLower or (not exactOnly and string.find(text, wantedLower, 1, true)) then
            return U.clickableOrSelf(item)
          end
        end
      end
    end
  end
  return nil
end

function U.findDirectByLabelInRoot(root, wanted, allowOffscreen)
  if not root then return nil end
  local byText = U.safeFind(root, { text = wanted })
  if byText and (allowOffscreen or byText.visible) then
    return U.clickableOrSelf(byText)
  end
  local byDesc = U.safeFind(root, { contentDescription = wanted })
  if byDesc and (allowOffscreen or byDesc.visible) then
    return U.clickableOrSelf(byDesc)
  end
  return nil
end

function U.findNodeByLabels(labels, container, exactOnly, allowOffscreen)
  if container then
    if exactOnly then
      for _, wanted in ipairs(labels) do
        local direct = U.findDirectByLabelInRoot(container, wanted, allowOffscreen)
        if direct then return direct end
      end
    end
    local items = U.safeFindAll(container, {}, C.MAX_SCAN_ITEMS)
    local hit = U.matchLabelsInList(items, labels, exactOnly, allowOffscreen)
    if hit then return hit end
    return nil
  end

  if exactOnly then
    for _, wanted in ipairs(labels) do
      local direct = U.findDirectByLabelInRoot(sf.screen, wanted, allowOffscreen)
      if direct then return direct end
      for _, win in ipairs(U.getWindows()) do
        local root = U.windowRoot(win)
        local winHit = U.findDirectByLabelInRoot(root, wanted, allowOffscreen)
        if winHit then return winHit end
      end
    end
  end

  local screenItems = U.safeFindAll(sf.screen, {}, C.MAX_SCAN_ITEMS)
  local hit = U.matchLabelsInList(screenItems, labels, exactOnly, allowOffscreen)
  if hit then return hit end

  for _, win in ipairs(U.getWindows()) do
    local root = U.windowRoot(win)
    if root then
      local winItems = U.safeFindAll(root, {}, C.MAX_SCAN_ITEMS)
      local winHit = U.matchLabelsInList(winItems, labels, exactOnly, allowOffscreen)
      if winHit then return winHit end
    end
  end

  return nil
end

function U.activateItem(item, verifyFn, waitMs, strictClickOnly)
  if not item then return false end

  if item.clickable then
    local okClick, clickRes = pcall(function() return item:click() end)
    if not verifyFn then return true end
    if U.waitFor(verifyFn, waitMs or 600) then return true end
    if strictClickOnly and okClick and clickRes ~= false then
      return false
    end
  end

  pcall(function() item:tap() end)
  if not verifyFn then return true end
  if U.waitFor(verifyFn, waitMs or 600) then return true end

  local cx, cy = U.getBoundsCenter(item)
  if cx and cy and sf.touch and type(sf.touch.tap) == 'function' then
    pcall(function() sf.touch.tap(cx, cy) end)
    if U.waitFor(verifyFn, waitMs or 700) then return true end
  end

  return false
end

function U.isListMessageRow(node, parent)
  if not node or not parent then return false end
  if U.shortId(parent) ~= C.ID.messageList then return false end
  local sid = U.shortId(node)
  if sid == C.ID.chatRow or C.DIVIDER_ROW_IDS[sid] then return false end
  return true
end

function U.findMessageRow(item)
  local node = item or sf.screen.focused()
  if not node then return nil end
  local sid = U.shortId(node)
  if sid == C.ID.chatRow or C.DIVIDER_ROW_IDS[sid] then return nil end
  if U.isMessageRowId(sid) then return node end
  for _ = 1, 15 do
    local okP, parent = pcall(function() return node:parent() end)
    if not okP or not parent then return nil end
    local psid = U.shortId(parent)
    if psid == C.ID.chatRow then return nil end
    if U.isMessageRowId(psid) then return parent end
    if U.isListMessageRow(node, parent) then
      return node
    end
    node = parent
  end
  return nil
end

function U.fastMessageRow(item)
  if not item then return nil end
  local sid = U.shortId(item)
  if sid == C.ID.chatRow or C.DIVIDER_ROW_IDS[sid] then return nil end
  if U.isMessageRowId(sid) then
    return item
  end
  local node = item
  for _ = 1, 8 do
    local okP, parent = pcall(function() return node:parent() end)
    if not okP or not parent then return nil end
    local psid = U.shortId(parent)
    if psid == C.ID.chatRow then
      return nil
    end
    if U.isMessageRowId(psid) then
      return parent
    end
    if U.isListMessageRow(node, parent) then
      return node
    end
    node = parent
  end
  return nil
end

function U.isOutgoingFast(row)
  if not row then return false end
  if U.safeFind(row, { id = 'status' }) ~= nil then
    return true
  end
  local main = U.safeFind(row, { id = 'main_layout' }) or U.safeFind(row, { id = 'polls_main_layout' })
  if main and row.bounds and main.bounds then
    local rb, mb = row.bounds, main.bounds
    if type(rb.right) == 'number' and type(rb.left) == 'number'
      and type(mb.right) == 'number' and type(mb.left) == 'number' then
      return (rb.right - mb.right) < (mb.left - rb.left)
    end
  end
  return false
end

function U.findNativeAction(node, patterns)
  if not node then return nil end
  local okA, actions = pcall(function() return node.actions end)
  if not okA or type(actions) ~= 'table' then return nil end
  for _, act in ipairs(actions) do
    local lbl = string.lower(U.trim(act and act.label or ''))
    if lbl ~= '' then
      for _, pat in ipairs(patterns) do
        if lbl == pat or string.find(lbl, pat, 1, true) then
          return act
        end
      end
    end
  end
  return nil
end

function U.triggerNativeAction(node, act)
  if not node or not act then return false end
  if type(act.run) == 'function' then
    local ok, res = pcall(function() return act.run() end)
    if ok and res ~= false then return true end
  end
  if act.id then
    local methodNames = { 'perform', 'performAction', 'action', 'doAction' }
    for _, m in ipairs(methodNames) do
      local fn = node[m]
      if type(fn) == 'function' then
        local ok, res = pcall(function() return fn(node, act.id) end)
        if ok and res ~= false then
          return true
        end
      end
    end
  end
  return false
end

function U.isShareableRow(row)
  if not row then return false end
  local rowId = U.shortId(row)
  if C.SHAREABLE_ROW_IDS[rowId] then
    return true
  end
  if rowId == 'conversation_row_text' or rowId == 'conversation_row_divider' then
    return false
  end
  local lower = string.lower(rowId)
  if string.find(lower, 'voice', 1, true)
    or string.find(lower, 'audio', 1, true)
    or string.find(lower, 'image', 1, true)
    or string.find(lower, 'photo', 1, true)
    or string.find(lower, 'video', 1, true)
    or string.find(lower, 'gif', 1, true)
    or string.find(lower, 'document', 1, true)
    or string.find(lower, 'album', 1, true)
    or string.find(lower, 'contact', 1, true)
    or string.find(lower, 'location', 1, true)
    or string.find(lower, 'media', 1, true)
    or string.find(lower, 'ptt', 1, true) then
    return true
  end
  if U.safeFind(row, { id = 'audio_seekbar' }) ~= nil
    or U.safeFind(row, { id = 'image' }) ~= nil
    or U.safeFind(row, { id = 'control_btn' }) ~= nil then
    return true
  end
  return false
end

function U.isDraftPaused()
  if U.findInActiveWindow(C.ID.previewPlayButton) then
    return true
  end
  local stopBtn = U.findInActiveWindow(C.ID.pauseResumeButton)
  if stopBtn and string.lower(U.itemLabel(stopBtn)) == 'resume' then
    return true
  end
  return false
end

function U.recordingOpened(timeoutMs)
  return U.waitFor(function()
    return U.findInActiveWindow(C.ID.pauseResumeButton)
  end, timeoutMs or 500) ~= nil
end

function U.selectionOpened(timeoutMs)
  return U.waitFor(function()
    return U.findInActiveWindow(C.ID.actionModeBar)
  end, timeoutMs or 600) ~= nil
end

function U.isPauseSpeechText(text)
  if type(text) ~= 'string' then return false end
  local lower = string.lower(U.trim(text))
  return lower == 'pause'
    or lower == 'pause, button'
    or lower == 'pause button'
    or string.find(lower, '^pause[%s,%.;:]') ~= nil
end

function U.isInsideConversation()
  return U.findInActiveWindow(C.ID.voiceButton) ~= nil
    or U.findInActiveWindow('conversation_contact_name') ~= nil
    or U.findInActiveWindow('entry') ~= nil
    or U.findInActiveWindow('send') ~= nil
end

-- ============================================================================
-- Reading Controls Item Order & Visibility Configuration (CFG)
-- ============================================================================

CFG.META = {
  audio = {
    title = 'Audio controls',
    defaultOrder = { 'next_audio', 'prev_audio', 'toggle_auto_play', 'seek_fwd', 'seek_rew', 'seek_jump', 'audio_speed' },
    items = {
      next_audio = 'Next voice/audio & play',
      prev_audio = 'Previous voice/audio & play',
      toggle_auto_play = 'Auto-play voice on swipe (On/Off)',
      seek_fwd = 'Seek: Forward (+10%)',
      seek_rew = 'Seek: Rewind (-10%)',
      seek_jump = 'Seek: Jump to position / %',
      audio_speed = 'Playback speed (1x / 1.5x / 2x)',
    },
  },
  message = {
    title = 'Message actions',
    defaultOrder = { 'reply', 'forward', 'view_contact', 'select_mode', 'info', 'share', 'gemini' },
    items = {
      reply = 'Reply',
      forward = 'Forward',
      view_contact = 'View contact',
      select_mode = 'Start selection mode',
      info = 'Message info (Sent messages only)',
      share = 'Share (Shareable content only)',
      gemini = 'Share to Gemini',
    },
  },
  chat = {
    title = 'Chat actions',
    defaultOrder = { 'toggle_hide_elements', 'clear_chat', 'clear_chat_direct' },
    items = {
      toggle_hide_elements = 'Hide/Show buttons inside messages',
      clear_chat = 'Clear Chat',
      clear_chat_direct = 'Clear Chat Without Ask',
    },
  },
}

function CFG.buildDefaultGroup(groupKey)
  local meta = CFG.META[groupKey]
  local list = {}
  for _, key in ipairs(meta.defaultOrder) do
    list[#list + 1] = { key = key, enabled = true }
  end
  return list
end

function CFG.buildDefault()
  return {
    showCustomizerEntry = true,
    audio = CFG.buildDefaultGroup('audio'),
    message = CFG.buildDefaultGroup('message'),
    chat = CFG.buildDefaultGroup('chat'),
  }
end

function CFG.normalizeGroup(groupKey, rawList)
  local meta = CFG.META[groupKey]
  if type(rawList) ~= 'table' or #rawList == 0 then
    return CFG.buildDefaultGroup(groupKey)
  end
  local seen = {}
  local merged = {}
  for _, entry in ipairs(rawList) do
    if type(entry) == 'table' and meta.items[entry.key] and not seen[entry.key] then
      seen[entry.key] = true
      merged[#merged + 1] = {
        key = entry.key,
        enabled = entry.enabled ~= false,
      }
    end
  end
  for _, key in ipairs(meta.defaultOrder) do
    if not seen[key] then
      merged[#merged + 1] = { key = key, enabled = true }
    end
  end
  return merged
end

function CFG.load()
  if CFG.config then return CFG.config end
  local loaded = nil
  if sf.storage and type(sf.storage.get) == 'function' and sf.json and type(sf.json.decode) == 'function' then
    local ok, raw = pcall(function() return sf.storage.get(C.CONFIG_STORAGE_KEY) end)
    if ok and type(raw) == 'string' and raw ~= '' then
      local okDec, decoded = pcall(function() return sf.json.decode(raw) end)
      if okDec and type(decoded) == 'table' then
        loaded = decoded
      end
    end
  end
  local showCustom = true
  if type(loaded) == 'table' and type(loaded.showCustomizerEntry) == 'boolean' then
    showCustom = loaded.showCustomizerEntry
  end
  CFG.config = {
    showCustomizerEntry = showCustom,
    audio = CFG.normalizeGroup('audio', loaded and loaded.audio),
    message = CFG.normalizeGroup('message', loaded and loaded.message),
    chat = CFG.normalizeGroup('chat', loaded and loaded.chat),
  }
  return CFG.config
end

function CFG.save()
  if not CFG.config then return end
  if sf.storage and type(sf.storage.set) == 'function' and sf.json and type(sf.json.encode) == 'function' then
    local okEnc, encoded = pcall(function() return sf.json.encode(CFG.config) end)
    if okEnc and type(encoded) == 'string' then
      pcall(function() sf.storage.set(C.CONFIG_STORAGE_KEY, encoded) end)
    end
  end
end

function CFG.editSlot(groupKey, slotIndex)
  local cfg = CFG.load()
  local list = cfg[groupKey]
  local meta = CFG.META[groupKey]
  local slot = list and list[slotIndex]
  if not slot or not meta then return end

  local label = meta.items[slot.key] or slot.key
  local statusText = slot.enabled and 'ON (Visible)' or 'OFF (Hidden)'

  local menuItems = {
    { id = 'up', title = 'Move Up' },
    { id = 'down', title = 'Move Down' },
    { id = 'top', title = 'Move to Top' },
    { id = 'bottom', title = 'Move to Bottom' },
    { id = 'toggle', title = 'Visibility: ' .. statusText },
    { id = 'back', title = 'Back to ' .. meta.title },
  }

  local labels = {}
  for i, m in ipairs(menuItems) do labels[i] = m.title end

  local ok, choice = pcall(function()
    return sf.ui.choose(meta.title .. ' - ' .. label, labels)
  end)
  if not ok or not choice then return end

  local chosenId = nil
  if type(choice) == 'number' then
    local idx = choice == 0 and 1 or choice
    chosenId = menuItems[idx] and menuItems[idx].id
  elseif type(choice) == 'string' then
    for _, m in ipairs(menuItems) do
      if m.title == choice then chosenId = m.id break end
    end
  end

  if not chosenId then return end

  if chosenId == 'up' then
    if slotIndex > 1 then
      list[slotIndex], list[slotIndex - 1] = list[slotIndex - 1], list[slotIndex]
      CFG.save()
      U.say('Moved up to position ' .. (slotIndex - 1))
    else
      U.say('Already at the top')
    end
  elseif chosenId == 'down' then
    if slotIndex < #list then
      list[slotIndex], list[slotIndex + 1] = list[slotIndex + 1], list[slotIndex]
      CFG.save()
      U.say('Moved down to position ' .. (slotIndex + 1))
    else
      U.say('Already at the bottom')
    end
  elseif chosenId == 'top' then
    if slotIndex > 1 then
      table.remove(list, slotIndex)
      table.insert(list, 1, slot)
      CFG.save()
      U.say('Moved to top')
    else
      U.say('Already at the top')
    end
  elseif chosenId == 'bottom' then
    if slotIndex < #list then
      table.remove(list, slotIndex)
      table.insert(list, slot)
      CFG.save()
      U.say('Moved to bottom')
    else
      U.say('Already at the bottom')
    end
  elseif chosenId == 'toggle' then
    slot.enabled = not slot.enabled
    CFG.save()
    U.say(label .. (slot.enabled and ' enabled' or ' hidden'))
  end

  CFG.openCustomizer(groupKey)
end

function CFG.openCustomizer(groupKey)
  if not sf.ui or type(sf.ui.choose) ~= 'function' then
    U.say('Dialog interface unavailable')
    return
  end

  local cfg = CFG.load()

  if not groupKey then
    local btnStatus = cfg.showCustomizerEntry and 'ON' or 'OFF'
    local entries = {
      { id = 'message', title = 'Message actions (Order & visibility)' },
      { id = 'audio', title = 'Audio controls (Order & visibility)' },
      { id = 'chat', title = 'Chat actions (Order & visibility)' },
      { id = 'toggle_btn', title = 'Show Customize button in controls: ' .. btnStatus },
      { id = 'reset', title = 'Reset all controls to defaults' },
    }
    local labels = {}
    for i, e in ipairs(entries) do labels[i] = e.title end

    local ok, choice = pcall(function()
      return sf.ui.choose('Customize WhatsApp Reading Controls', labels)
    end)
    if not ok or not choice then return end

    local chosen = nil
    if type(choice) == 'number' then
      local idx = choice == 0 and 1 or choice
      chosen = entries[idx] and entries[idx].id
    elseif type(choice) == 'string' then
      for _, e in ipairs(entries) do
        if e.title == choice then chosen = e.id break end
      end
    end

    if not chosen then return end
    if chosen == 'toggle_btn' then
      cfg.showCustomizerEntry = not cfg.showCustomizerEntry
      CFG.save()
      U.say(cfg.showCustomizerEntry and 'Customize button shown in controls' or 'Customize button hidden from controls')
      CFG.openCustomizer()
    elseif chosen == 'reset' then
      CFG.config = CFG.buildDefault()
      CFG.save()
      U.say('All reading controls reset to defaults')
      CFG.openCustomizer()
    else
      CFG.openCustomizer(chosen)
    end
    return
  end

  local meta = CFG.META[groupKey]
  local list = cfg[groupKey]
  if not meta or not list then return end

  local entries = {}
  for i, slot in ipairs(list) do
    local badge = slot.enabled and '[ON]' or '[Hidden]'
    entries[#entries + 1] = {
      kind = 'slot',
      slotIndex = i,
      title = i .. '. ' .. badge .. ' ' .. (meta.items[slot.key] or slot.key),
    }
  end
  entries[#entries + 1] = { kind = 'back', title = 'Back to Categories' }

  local labels = {}
  for i, e in ipairs(entries) do labels[i] = e.title end

  local ok, choice = pcall(function()
    return sf.ui.choose('Customize ' .. meta.title, labels)
  end)
  if not ok or not choice then return end

  local selected = nil
  if type(choice) == 'number' then
    local idx = choice == 0 and 1 or choice
    selected = entries[idx]
  elseif type(choice) == 'string' then
    for _, e in ipairs(entries) do
      if e.title == choice then selected = e break end
    end
  end

  if not selected then return end
  if selected.kind == 'back' then
    CFG.openCustomizer()
  elseif selected.kind == 'slot' then
    CFG.editSlot(groupKey, selected.slotIndex)
  end
end

-- ============================================================================
-- Clear Chat Automation (CHAT)
-- ============================================================================

function CHAT.dismissSelectionBarIfOpen()
  local actionBar = U.findInActiveWindow(C.ID.actionModeBar)
  if not actionBar then return true end

  if sf.system and type(sf.system.back) == 'function' then
    pcall(function() sf.system.back() end)
  else
    local btns = U.safeFindAll(actionBar, { clickable = true }, 10)
    if type(btns) == 'table' then
      for _, b in ipairs(btns) do
        local lbl = string.lower(U.itemLabel(b))
        if lbl == 'navigate up' or lbl == 'close' or lbl == 'back' then
          pcall(function() b:click() end)
          break
        end
      end
    end
  end

  return U.waitFor(function()
    return U.findInActiveWindow(C.ID.actionModeBar) == nil
  end, 600) ~= nil
end

function CHAT.findToolbarMoreOptions()
  local overflows = U.safeFindAll(sf.screen, { id = C.ID.moreOptions }, 10)
  if type(overflows) == 'table' then
    for _, item in ipairs(overflows) do
      if item and item.visible then
        local p = item:parent()
        if not p or U.shortId(p) ~= C.ID.actionModeBar then
          return U.clickableOrSelf(item)
        end
      end
    end
  end

  local byLabel = U.findNodeByLabels({ 'More options' }, nil, true)
  if byLabel then
    local p = byLabel:parent()
    if not p or U.shortId(p) ~= C.ID.actionModeBar then
      return byLabel
    end
  end
  return nil
end

function CHAT.findPopupMenuItem(labels)
  local function scanTitles(root)
    local titles = U.safeFindAll(root, { id = C.ID.popupItemTitle }, 30)
    if type(titles) == 'table' then
      for _, wanted in ipairs(labels) do
        local wantedLower = string.lower(wanted)
        for _, t in ipairs(titles) do
          if t and t.visible then
            local txt = string.lower(U.trim(t.text))
            if txt == wantedLower then
              local p = t:parent()
              if p and p.clickable then
                return p
              end
            end
          end
        end
      end
    end
    return nil
  end

  local hit = scanTitles(sf.screen)
  if hit then return hit end

  for _, win in ipairs(U.getWindows()) do
    local root = U.windowRoot(win)
    if root then
      hit = scanTitles(root)
      if hit then return hit end
    end
  end

  return U.findNodeByLabels(labels, nil, true)
end

function CHAT.isSecondPopupMenuOpen()
  return CHAT.findPopupMenuItem(C.CLEAR_CHAT_LABELS) ~= nil
    or CHAT.findPopupMenuItem({ 'Export chat', 'Add shortcut' }) ~= nil
end

function CHAT.findClearConfirmButton()
  local primaryBtn = U.findAcrossWindows('primary_button', true)
  if primaryBtn then
    local lbl = string.lower(U.itemLabel(primaryBtn))
    if lbl == '' or string.find(lbl, 'clear', 1, true) then
      return U.clickableOrSelf(primaryBtn)
    end
  end

  local b1 = U.findAcrossWindows('button1', true)
  if b1 then
    local lbl = string.lower(U.itemLabel(b1))
    if lbl ~= '' and lbl ~= 'cancel' then
      return U.clickableOrSelf(b1)
    end
  end

  local function scanButtons(root)
    local items = U.safeFindAll(root, {}, C.MAX_SCAN_ITEMS)
    if type(items) ~= 'table' then return nil end
    for _, it in ipairs(items) do
      if it then
        local sid = U.shortId(it)
        local cls = it.className or ''
        local lbl = string.lower(U.trim(it.text) ~= '' and U.trim(it.text) or U.trim(it.contentDescription))
        if sid == 'primary_button' then
          return U.clickableOrSelf(it)
        end
        if (string.find(cls, 'Button', 1, true) or it.clickable) and lbl ~= '' then
          if string.find(lbl, '^clear chat%s*%(') or lbl == 'clear messages' then
            return U.clickableOrSelf(it)
          end
        end
      end
    end
    return nil
  end

  local found = scanButtons(sf.screen)
  if found then return found end

  for _, win in ipairs(U.getWindows()) do
    local root = U.windowRoot(win)
    if root then
      found = scanButtons(root)
      if found then return found end
    end
  end

  return nil
end

function CHAT.isBottomSheetOpen()
  local focused = sf.screen.focused()
  if focused then
    local fid = U.shortId(focused)
    if fid == 'primary_button'
      or fid == 'dialog_clear_messages_all_container_layout'
      or fid == 'dialog_clear_messages_all_text'
      or fid == 'dialog_clear_messages_media_container_layout'
      or fid == 'media_clear_chats_bottom_sheet_dialog_starred_messages_checkbox'
      or fid == 'dialog_clear_messages_all_header_container_icon'
      or fid == 'wds_bottom_sheet_handle_view' then
      return true
    end
  end

  local sheetIds = {
    'design_bottom_sheet',
    'dialog_clear_messages_all_container_layout',
    'dialog_clear_messages_all_text',
    'dialog_clear_messages_media_container_layout',
    'media_clear_chats_bottom_sheet_dialog_starred_messages_checkbox',
    'dialog_clear_messages_all_header_container_icon',
    'wds_bottom_sheet_handle_view',
    'button2',
  }
  for _, sid in ipairs(sheetIds) do
    if U.findAcrossWindows(sid, true) ~= nil then
      return true
    end
  end

  if CHAT.findClearConfirmButton() ~= nil then
    return true
  end

  if U.findNodeByLabels({ 'All messages', 'Media files only', 'Clear starred messages', 'Clear chat (' }, nil, false, true) ~= nil then
    return true
  end

  return false
end

function CHAT.clearCurrent(skipConfirm)
  U.unmuteFeedback()
  U.logDebug('ClearChat started (skipConfirm=' .. tostring(skipConfirm) .. ')')

  sf.sleep(100)

  if not U.isInsideConversation() then
    sf.playSound('beep')
    U.say('Open a WhatsApp chat first')
    return
  end

  if not CHAT.dismissSelectionBarIfOpen() then
    sf.playSound('beep')
    U.say('Exit message selection first')
    return
  end

  local moreOptionsBtn = CHAT.findToolbarMoreOptions()
  if not moreOptionsBtn then
    sf.playSound('beep')
    U.say('More options button not found')
    return
  end

  local menuOpened = U.activateItem(moreOptionsBtn, function()
    return CHAT.findPopupMenuItem(C.MORE_LABELS) ~= nil
      or CHAT.findPopupMenuItem(C.CLEAR_CHAT_LABELS) ~= nil
  end, 900, false)

  if not menuOpened then
    sf.playSound('beep')
    U.say('More options menu did not open')
    return
  end

  sf.sleep(80)
  local clearMenuItem = CHAT.findPopupMenuItem(C.CLEAR_CHAT_LABELS)
  if not clearMenuItem then
    local moreSubBtn = CHAT.findPopupMenuItem(C.MORE_LABELS)
    if not moreSubBtn then
      sf.playSound('beep')
      U.say('More option not found')
      return
    end

    local subOpened = U.activateItem(moreSubBtn, function()
      return CHAT.findPopupMenuItem(C.CLEAR_CHAT_LABELS) ~= nil
    end, 900, false)

    if not subOpened then
      sf.playSound('beep')
      U.say('Clear chat option not found')
      return
    end
  end

  sf.sleep(100)
  clearMenuItem = CHAT.findPopupMenuItem(C.CLEAR_CHAT_LABELS)
  if not clearMenuItem then
    sf.playSound('beep')
    U.say('Clear chat option not found')
    return
  end

  local popupClosedOrSheetOpen = function()
    return CHAT.isBottomSheetOpen() or (not CHAT.isSecondPopupMenuOpen())
  end

  local triggered = false
  if clearMenuItem.clickable then
    pcall(function() clearMenuItem:click() end)
    triggered = U.waitFor(popupClosedOrSheetOpen, 550) ~= nil
  end

  if not triggered then
    clearMenuItem = CHAT.findPopupMenuItem(C.CLEAR_CHAT_LABELS) or clearMenuItem
    pcall(function() clearMenuItem:tap() end)
    triggered = U.waitFor(popupClosedOrSheetOpen, 550) ~= nil
  end

  if not triggered then
    clearMenuItem = CHAT.findPopupMenuItem(C.CLEAR_CHAT_LABELS) or clearMenuItem
    local cx, cy = U.getBoundsCenter(clearMenuItem)
    if cx and cy and sf.touch and type(sf.touch.tap) == 'function' then
      pcall(function() sf.touch.tap(cx, cy) end)
      triggered = U.waitFor(popupClosedOrSheetOpen, 650) ~= nil
    end
  end

  if not triggered then
    sf.playSound('beep')
    U.say('Could not click Clear chat')
    return
  end

  local sheetOpened = U.waitFor(CHAT.isBottomSheetOpen, 3500, 50) ~= nil
  if not sheetOpened then
    sf.playSound('beep')
    U.say('Clear chat options did not open')
    return
  end

  if not skipConfirm then
    return
  end

  local confirmBtn = U.waitFor(CHAT.findClearConfirmButton, 1000, 50)
  if not confirmBtn then
    sf.playSound('beep')
    U.say('Confirm clear chat button not found')
    return
  end

  sf.sleep(160)
  confirmBtn = CHAT.findClearConfirmButton() or confirmBtn

  local cleared = U.activateItem(confirmBtn, function()
    return not CHAT.isBottomSheetOpen()
  end, 1200, false)

  if cleared then
    U.say('Chat cleared')
  else
    sf.playSound('beep')
    U.say('Could not confirm clear chat')
  end
end

-- ============================================================================
-- Audio Playback, Skip, SeekBar & Speed Engine (AUDIO)
-- ============================================================================

function AUDIO.isPauseLabel(lbl)
  if not lbl or lbl == '' then return false end
  local l = string.lower(U.trim(lbl))
  return l == 'pause'
    or string.find(l, '^pause[%s,%.;:]') ~= nil
    or string.find(l, 'pause voice', 1, true) ~= nil
    or string.find(l, 'pause audio', 1, true) ~= nil
end

function AUDIO.isPlayLabel(lbl)
  if not lbl or lbl == '' then return false end
  local l = string.lower(U.trim(lbl))
  return l == 'play'
    or string.find(l, '^play[%s,%.;:]') ~= nil
    or string.find(l, 'play voice', 1, true) ~= nil
    or string.find(l, 'play audio', 1, true) ~= nil
end

function AUDIO.getRowControlBtn(row)
  if not row then return nil end
  return U.safeFind(row, { id = 'control_btn' })
end

function AUDIO.isRowPlaying(row)
  local btn = AUDIO.getRowControlBtn(row)
  if not btn then return false end
  return AUDIO.isPauseLabel(U.itemLabel(btn))
end

function AUDIO.rowSignature(row)
  if not row then return '' end
  local sid = U.shortId(row)
  local main = U.safeFind(row, { id = 'main_layout' })
  local desc = main and U.trim(main.contentDescription) or ''
  if desc ~= '' then
    return sid .. '|' .. desc
  end
  local d = U.safeFind(row, { id = 'date' })
  local f = U.safeFind(row, { id = 'description' })
  local m = U.safeFind(row, { id = 'message_text' })
  return sid .. '|' .. U.trim(d and d.text or '') .. '|' .. U.trim(f and f.text or '') .. '|' .. U.trim(m and m.text or '')
end

function AUDIO.isAnyOtherPlaying(excludeRow)
  local excludeBtn = excludeRow and AUDIO.getRowControlBtn(excludeRow) or nil

  local btns = U.safeFindAll(sf.screen, { id = 'control_btn' }, 15)
  if type(btns) == 'table' then
    for _, btn in ipairs(btns) do
      if btn and btn.visible then
        local isSame = excludeBtn ~= nil and (btn == excludeBtn or (btn.handle and btn.handle == excludeBtn.handle) or U.sameBounds(btn, excludeBtn))
        if not isSame and AUDIO.isPauseLabel(U.itemLabel(btn)) then
          return true
        end
      end
    end
  end

  for _, wanted in ipairs({ 'Pause', 'Pause voice message', 'Pause audio' }) do
    local pBtn = U.safeFind(sf.screen, { contentDescription = wanted })
    if pBtn and pBtn.visible then
      local sid = U.shortId(pBtn)
      local isSame = excludeBtn ~= nil and (pBtn == excludeBtn or (pBtn.handle and pBtn.handle == excludeBtn.handle) or U.sameBounds(pBtn, excludeBtn))
      if not isSame and sid ~= C.ID.pauseResumeButton then
        return true
      end
    end
  end

  return false
end

function AUDIO.findPlayingRow()
  local list = U.findInActiveWindow(C.ID.messageList)
  if not list then return nil end
  local okC, children = pcall(function() return list:children() end)
  if not okC or type(children) ~= 'table' then return nil end
  for _, child in ipairs(children) do
    if U.isVoiceOrAudioRow(child) and AUDIO.isRowPlaying(child) then
      return child
    end
  end
  return nil
end

function AUDIO.playRow(row, quiet)
  if not row then return false end
  local btn = AUDIO.getRowControlBtn(row)
  if not btn then return false end

  local lbl = U.itemLabel(btn)
  if AUDIO.isPauseLabel(lbl) then
    return true
  end

  local isPlayable = AUDIO.isPlayLabel(lbl) or ((btn.className or ''):sub(-11) == 'ImageButton')
  if not isPlayable then
    if not quiet then
      U.say('Download audio first')
    end
    return false
  end

  if quiet then
    S.suppressUntil = sf.clock() + 850
    U.stopSpeechNow()
  end

  local okClick, res = pcall(function() return btn:click() end)
  if not okClick or res == false then
    pcall(function() btn:tap() end)
  end
  return true
end

function AUDIO.listEdgeSignatures(list)
  if not list then return '', '' end
  local okC, children = pcall(function() return list:children() end)
  if not okC or type(children) ~= 'table' or #children == 0 then
    return '', ''
  end
  return AUDIO.rowSignature(children[1]), AUDIO.rowSignature(children[#children])
end

function AUDIO.scrollList(list, direction)
  if not list then return false end
  local beforeFirst, beforeLast = AUDIO.listEdgeSignatures(list)

  local scrolled = false
  if direction == 1 then
    local ok, res = pcall(function() return list:scrollForward() end)
    scrolled = ok and res ~= false
  else
    local ok, res = pcall(function() return list:scrollBackward() end)
    scrolled = ok and res ~= false
  end

  if scrolled then
    sf.sleep(280)
    local freshList = U.findInActiveWindow(C.ID.messageList) or list
    local afterFirst, afterLast = AUDIO.listEdgeSignatures(freshList)
    if afterFirst ~= beforeFirst or afterLast ~= beforeLast then
      return true
    end
  end

  local b = list.bounds
  if type(b) == 'table' and sf.touch and type(sf.touch.swipe) == 'function' then
    local left = b.left or b.x
    local right = b.right or (b.x and b.width and (b.x + b.width))
    local top = b.top or b.y
    local bottom = b.bottom or (b.y and b.height and (b.y + b.height))
    if left and right and top and bottom then
      local cx = math.floor((left + right) / 2)
      local height = bottom - top
      local lowY = math.floor(top + height * 0.78)
      local highY = math.floor(top + height * 0.24)
      if direction == 1 then
        pcall(function() sf.touch.swipe(cx, lowY, cx, highY, 260) end)
      else
        pcall(function() sf.touch.swipe(cx, highY, cx, lowY, 260) end)
      end
      sf.sleep(320)
      local freshList = U.findInActiveWindow(C.ID.messageList) or list
      local afterFirst, afterLast = AUDIO.listEdgeSignatures(freshList)
      if afterFirst ~= beforeFirst or afterLast ~= beforeLast then
        return true
      end
    end
  end

  return false
end

function AUDIO.skip(direction, autoPlay, targetNode)
  U.unmuteFeedback()

  if not U.isInsideConversation() then
    sf.playSound('beep')
    U.say('Open a WhatsApp chat first')
    return
  end

  local list = U.findInActiveWindow(C.ID.messageList)
  if not list then
    sf.playSound('beep')
    U.say('Message list not found')
    return
  end

  local anchorRow = U.fastMessageRow(targetNode or sf.screen.focused()) or AUDIO.findPlayingRow()
  local anchorSig = anchorRow and AUDIO.rowSignature(anchorRow) or nil
  if (not anchorSig or anchorSig == '') and S.lastSkippedAudioSig and (sf.clock() - S.lastSkippedAudioTime < 15000) then
    anchorSig = S.lastSkippedAudioSig
  end

  local seenSigs = {}
  local foundRow = nil

  for page = 0, C.MAX_AUDIO_SCROLL_PAGES do
    list = U.findInActiveWindow(C.ID.messageList)
    if not list then break end

    local okC, children = pcall(function() return list:children() end)
    if not okC or type(children) ~= 'table' or #children == 0 then break end

    local curIdx = nil
    if anchorRow or (anchorSig and anchorSig ~= '') then
      for i, child in ipairs(children) do
        if (anchorRow and child == anchorRow) or (anchorSig and anchorSig ~= '' and AUDIO.rowSignature(child) == anchorSig) then
          curIdx = i
          break
        end
      end
    end

    if curIdx then
      if direction == 1 then
        for i = curIdx + 1, #children do
          if U.isVoiceOrAudioRow(children[i]) then foundRow = children[i] break end
        end
      else
        for i = curIdx - 1, 1, -1 do
          if U.isVoiceOrAudioRow(children[i]) then foundRow = children[i] break end
        end
      end
    elseif page == 0 then
      if direction == 1 then
        for i = 1, #children do
          if U.isVoiceOrAudioRow(children[i]) then foundRow = children[i] break end
        end
      else
        for i = #children, 1, -1 do
          if U.isVoiceOrAudioRow(children[i]) then foundRow = children[i] break end
        end
      end
    else
      if direction == 1 then
        for i = 1, #children do
          local sig = AUDIO.rowSignature(children[i])
          if U.isVoiceOrAudioRow(children[i]) and not seenSigs[sig] then foundRow = children[i] break end
        end
      else
        for i = #children, 1, -1 do
          local sig = AUDIO.rowSignature(children[i])
          if U.isVoiceOrAudioRow(children[i]) and not seenSigs[sig] then foundRow = children[i] break end
        end
      end
    end

    if foundRow then break end

    for _, child in ipairs(children) do
      local sig = AUDIO.rowSignature(child)
      if sig ~= '' then seenSigs[sig] = true end
    end
    anchorRow = nil

    if page == C.MAX_AUDIO_SCROLL_PAGES then break end
    if not AUDIO.scrollList(list, direction) then break end
  end

  if not foundRow then
    sf.playSound('beep')
    U.say(direction == 1 and 'No next voice or audio message' or 'No previous voice or audio message')
    return
  end

  S.lastSkippedAudioSig = AUDIO.rowSignature(foundRow)
  S.lastSkippedAudioTime = sf.clock()

  local bar = U.safeFind(foundRow, { id = 'audio_seekbar' })
  if bar and bar.bounds then
    S.cachedAudioBounds = bar.bounds
    S.cachedAudioTime = sf.clock()
  end

  if autoPlay then
    S.suppressUntil = sf.clock() + 900
    U.stopSpeechNow()
    pcall(function() foundRow:focus() end)
    sf.sleep(60)
    local played = AUDIO.playRow(foundRow, true)
    if not played then
      U.unmuteFeedback()
      U.say('Voice message focused, tap to download')
    end
  else
    pcall(function() foundRow:focus() end)
  end
end

function AUDIO.findSeekBar(container)
  if not container then return nil end
  local bar = U.safeFind(container, { id = 'audio_seekbar' })
  if bar and bar.visible then return bar end

  bar = U.safeFind(container, { className = 'SeekBar' })
  if bar and bar.visible then return bar end

  local items = U.safeFindAll(container, {}, C.MAX_ROW_ITEMS)
  if type(items) == 'table' then
    for _, item in ipairs(items) do
      if item and item.visible then
        local sid = U.shortId(item)
        local cls = item.className or ''
        if sid == 'audio_seekbar' or string.find(cls, 'SeekBar', 1, true) then
          return item
        end
      end
    end
  end
  return nil
end

function AUDIO.getActiveBounds(targetNode)
  local row = targetNode or sf.screen.focused()
  if row then
    local r = U.fastMessageRow(row) or row
    local bar = AUDIO.findSeekBar(r)
    if bar and bar.bounds then return bar.bounds end
  end

  local allItems = U.safeFindAll(sf.screen, {}, C.MAX_SCAN_ITEMS)
  if type(allItems) == 'table' then
    for _, it in ipairs(allItems) do
      if it and it.visible and (U.shortId(it) == 'audio_seekbar' or string.find(it.className or '', 'SeekBar', 1, true)) then
        if it.bounds then return it.bounds end
      end
    end
  end

  if S.cachedAudioBounds and (sf.clock() - S.cachedAudioTime < 15000) then
    return S.cachedAudioBounds
  end

  return nil
end

function AUDIO.seekTo(percent, targetNode)
  local b = AUDIO.getActiveBounds(targetNode)
  if not b then
    sf.playSound('beep')
    U.say('No active audio or voice note found')
    return false
  end

  local left = b.left or b.x
  local right = b.right or (b.x and b.width and (b.x + b.width))
  local top = b.top or b.y
  local bottom = b.bottom or (b.y and b.height and (b.y + b.height))

  if not left or not right or not top or not bottom then
    U.say('Cannot determine audio seekbar boundaries')
    return false
  end

  local width = right - left
  local height = bottom - top
  if width <= 0 or height <= 0 then return false end

  percent = math.max(1, math.min(99, percent))
  S.currentAudioPercent = percent

  local midY = math.floor(top + (height / 2))
  local targetX = math.floor(left + (width * (percent / 100)))
  local startX = math.max(left + 2, targetX - 25)
  local endX = math.min(right - 2, targetX + 15)

  if sf.touch and type(sf.touch.swipe) == 'function' then
    local ok = pcall(function() sf.touch.swipe(startX, midY, endX, midY, 100) end)
    if not ok then
      pcall(function() sf.touch.swipe(startX, midY, endX, midY) end)
    end
    S.lastManualSeekTime = sf.clock()
    U.say(percent .. '%')
    return true
  end

  if sf.touch and type(sf.touch.tap) == 'function' then
    pcall(function() sf.touch.tap(targetX, midY) end)
    S.lastManualSeekTime = sf.clock()
    U.say(percent .. '%')
    return true
  end

  U.say('Touch simulation unavailable')
  return false
end

function AUDIO.seekRelative(deltaPercent, targetNode)
  local nextPct = math.max(0, math.min(100, S.currentAudioPercent + deltaPercent))
  AUDIO.seekTo(nextPct, targetNode)
end

function AUDIO.openSeekDialog(targetNode)
  local b = AUDIO.getActiveBounds(targetNode)
  if not b then
    sf.playSound('beep')
    U.say('No audio message found')
    return
  end

  if not sf.ui or type(sf.ui.choose) ~= 'function' then
    AUDIO.seekRelative(10, targetNode)
    return
  end

  local currentLabel = S.currentAudioPercent > 0 and (' (Now: ' .. S.currentAudioPercent .. '%)') or ''
  local seekOptions = {
    { title = 'Forward 10%', pct = S.currentAudioPercent + 10 },
    { title = 'Rewind 10%', pct = S.currentAudioPercent - 10 },
    { title = 'Forward 25%', pct = S.currentAudioPercent + 25 },
    { title = 'Rewind 25%', pct = S.currentAudioPercent - 25 },
    { title = 'Jump to Start (0%)', pct = 0 },
    { title = 'Jump to 25% (Quarter)', pct = 25 },
    { title = 'Jump to 50% (Middle)', pct = 50 },
    { title = 'Jump to 75% (Three quarters)', pct = 75 },
    { title = 'Jump to 90% (Near end)', pct = 90 },
  }

  local labels = {}
  for i, opt in ipairs(seekOptions) do labels[i] = opt.title end

  local ok, choice = pcall(function() return sf.ui.choose('Audio Seek' .. currentLabel, labels) end)
  if not ok or not choice then return end

  local selected = nil
  if type(choice) == 'number' then
    selected = choice == 0 and seekOptions[1] or seekOptions[choice]
  elseif type(choice) == 'string' then
    for _, opt in ipairs(seekOptions) do
      if opt.title == choice then selected = opt break end
    end
  end

  if selected then
    AUDIO.seekTo(selected.pct, targetNode)
  end
end

function AUDIO.isSpeedNode(item)
  if not item or not item.visible then return false end
  local sid = U.shortId(item)
  for _, wantedId in ipairs(C.SPEED_IDS) do
    if sid == wantedId then return true end
  end
  local lbl = string.lower(U.itemLabel(item))
  if lbl == '' then return false end
  if lbl == '1x' or lbl == '1.5x' or lbl == '2x' or lbl == '1.0x' or lbl == '2.0x' then
    return true
  end
  return string.find(lbl, 'playback speed', 1, true) ~= nil
end

function AUDIO.findSpeedButton(targetNode)
  local row = targetNode or sf.screen.focused()
  if row then
    local r = U.fastMessageRow(row) or row
    local items = U.safeFindAll(r, {}, C.MAX_ROW_ITEMS)
    if type(items) == 'table' then
      for _, it in ipairs(items) do
        if AUDIO.isSpeedNode(it) then return U.clickableOrSelf(it) end
      end
    end
  end

  local screenItems = U.safeFindAll(sf.screen, {}, C.MAX_SCAN_ITEMS)
  if type(screenItems) == 'table' then
    for _, it in ipairs(screenItems) do
      if AUDIO.isSpeedNode(it) then return U.clickableOrSelf(it) end
    end
  end

  return nil
end

function AUDIO.toggleSpeed(targetNode)
  local speedBtn = AUDIO.findSpeedButton(targetNode)
  if not speedBtn then
    sf.playSound('beep')
    U.say('Play the audio first to change playback speed')
    return
  end

  local beforeLabel = U.itemLabel(speedBtn)
  U.activateItem(speedBtn, nil, 300)
  sf.sleep(120)

  local updatedBtn = AUDIO.findSpeedButton(targetNode)
  local afterLabel = updatedBtn and U.itemLabel(updatedBtn) or ''
  if afterLabel ~= '' and afterLabel ~= beforeLabel then
    U.say('Speed ' .. afterLabel)
  else
    U.say('Playback speed toggled')
  end
end

-- ============================================================================
-- Single-Item Message Reading Engine (READ)
-- ============================================================================

function READ.listOf(item)
  if not item then return nil end
  local sid = U.shortId(item)
  if sid == C.ID.chatRow or C.DIVIDER_ROW_IDS[sid] then
    return nil
  end
  local okP, parent = pcall(function() return item:parent() end)
  if okP and parent and (parent.id or ''):sub(-5) == '/list' then
    return parent
  end
end

function READ.readRow(row, list)
  local items = U.safeFindAll(row, {}, C.MAX_ROW_ITEMS) or {}
  local by_id = {}
  for _, item in ipairs(items) do
    local id = U.shortId(item)
    if id ~= '' then
      local found = by_id[id]
      if not found then
        found = {}
        by_id[id] = found
      end
      found[#found + 1] = item
    end
  end
  return { node = row, list = list, items = items, by_id = by_id }
end

function READ.first(r, id)
  local found = r.by_id[id]
  return found and found[1]
end

function READ.allOf(r, id, limit)
  local found = r.by_id[id] or {}
  local result = {}
  for i = 1, math.min(#found, limit) do
    result[i] = found[i]
  end
  return result
end

function READ.textIn(r, id)
  local found = READ.first(r, id)
  return found and U.clean(found.text) or ''
end

function READ.mainOf(r)
  return READ.first(r, 'main_layout') or READ.first(r, 'polls_main_layout')
end

function READ.isOutgoing(r)
  if not r then return false end
  if READ.first(r, 'status') then
    return true
  end
  local main = READ.mainOf(r)
  local row = r.node
  return main ~= nil and row.bounds.right - main.bounds.right < main.bounds.left - row.bounds.left
end

function READ.contactName(list)
  if not list then return '' end
  local chat = S.chats[list.handle]
  if not chat then
    local is_group = false
    for _, id in ipairs({ 'name_in_group_tv', 'group_profile_pic', 'group_profile_initials' }) do
      if list:find(id) then
        is_group = true
        break
      end
    end
    local title = not is_group and sf.screen.find('conversation_contact_name') or nil
    chat = { name = title and U.clean(title.text) or '' }
    S.chats[list.handle] = chat
  end
  return chat.name
end

function READ.splitTime(rest)
  local cleanedRest = U.clean(rest or '')
  local init = 1
  while true do
    local s, e, time = cleanedRest:find(',%s*(%d%d?:%d%d)', init)
    if not s then return nil end
    local tail = cleanedRest:sub(e + 1)
    local ampm = tail:match('^%s*[aApP]%.?[mM]%.?')
    if ampm then
      time = U.clean(time .. ampm)
      tail = tail:sub(#ampm + 1)
    end
    tail = U.trim(tail)
    if tail == '' or tail == '.' then
      return U.clean(cleanedRest:sub(1, s - 1)), time, nil
    end
    local state = tail:match('^,%s*(.*)$')
    if state then
      return U.clean(cleanedRest:sub(1, s - 1)), time, U.clean(state)
    end
    init = s + 1
  end
end

function READ.voiceOf(r)
  if r.voice == nil then
    r.voice = false
    local main = READ.first(r, 'main_layout')
    local description = U.clean(main and main.contentDescription or '')
    local lowerDesc = string.lower(description)
    local voice_at = lowerDesc:find(', voice message', 1, true)
    local audio_at = lowerDesc:find(', audio message', 1, true)
    local at = voice_at and audio_at and math.min(voice_at, audio_at) or voice_at or audio_at
    local sender = ''
    local rest = nil

    if at then
      sender = U.clean(description:sub(1, at - 1))
      rest = description:sub(at + 2)
    elseif lowerDesc:sub(1, 13) == 'voice message' or lowerDesc:sub(1, 13) == 'audio message' then
      rest = description
    end

    if rest then
      local file = U.shortId(r.node) == 'conversation_row_audio' and READ.textIn(r, 'description') or ''
      local body, time, state = READ.splitTime(rest)
      r.voice = {
        sender = sender,
        body = U.join({ body or rest, file }, ', '),
        time = time or '',
        state = state or '',
      }
    end
  end
  return r.voice or nil
end

function READ.pollOf(r)
  if r.poll == nil then
    r.poll = false
    local main = READ.first(r, 'polls_main_layout')
    if main then
      local name = READ.textIn(r, 'poll_name')
      local description = U.clean(main.contentDescription or '')
      local end_at = description:find(', ' .. name .. '.', 1, true)
      local parts = { tr('poll') .. ': ' .. name, READ.textIn(r, 'poll_type_text') }
      for _, option in ipairs(READ.allOf(r, 'poll_option_main_layout', C.MAX_OPTIONS)) do
        local label = U.clean(option.contentDescription)
        parts[#parts + 1] = option.checked and (tr('selected') .. ' ' .. label) or label
      end
      local prefix = 'Poll from '
      r.poll = {
        sender = description:sub(1, #prefix) == prefix and end_at
            and U.clean(description:sub(#prefix + 1, end_at - 1)) or '',
        body = U.join(parts, '. '),
      }
    end
  end
  return r.poll or nil
end

function READ.senderOf(r, depth)
  depth = depth or 3
  local named = READ.textIn(r, 'name_in_group_tv')
  if named ~= '' then return named end
  local known = (READ.voiceOf(r) or READ.pollOf(r) or {}).sender
  if U.present(known) then return known end
  if READ.isOutgoing(r) then return tr('You') end
  if depth > 0 and r.list then
    local rows = r.rows or r.list:children()
    for i, sibling in ipairs(rows) do
      if sibling == r.node then
        local previous = i > 1 and rows[i - 1] or nil
        if previous then
          local p = READ.readRow(previous, r.list)
          p.rows = rows
          if not READ.isOutgoing(p) then
            local name = U.present(READ.senderOf(p, depth - 1))
            if name then return name end
          end
        end
        break
      end
    end
  end
  return READ.contactName(r.list)
end

function READ.elapsedOf(r)
  local seek_bar = READ.first(r, 'audio_seekbar')
  local elapsed = seek_bar and U.clean(seek_bar.contentDescription or ''):match('^Voice message, (.*) elapsed$')
  if elapsed and elapsed ~= '0 seconds' then
    return elapsed .. ' ' .. tr('elapsed')
  end
  return ''
end

function READ.labelOf(item, depth)
  depth = depth or C.LABEL_DEPTH
  local own = U.clean(U.present(item.contentDescription) or item.text)
  if own ~= '' or depth == 0 then return own end
  local okC, children = pcall(function() return item:children() end)
  if not okC or type(children) ~= 'table' then return '' end
  for _, child in ipairs(children) do
    local label = READ.labelOf(child, depth - 1)
    if label ~= '' then return label end
  end
  return ''
end

function READ.documentOf(r)
  if U.shortId(r.node) ~= 'conversation_row_document' then return '' end
  local content = READ.first(r, 'content')
  local label = content and READ.labelOf(content) or ''
  return label ~= '' and (tr('document') .. ': ' .. label) or tr('document')
end

function READ.photoOf(r)
  if U.shortId(r.node) ~= 'conversation_row_image' then return '' end
  local image = READ.first(r, 'image')
  local label = U.clean(image and image.contentDescription)
  if label == '' or label:lower() == 'enlarge photo' then return tr('photo') end
  if label:sub(1, 5):lower() == 'photo' then return tr('photo') .. label:sub(6) end
  return label
end

function READ.replyOf(r)
  local author = READ.textIn(r, 'quoted_title')
  local quoted = READ.textIn(r, 'quoted_text')
  if author == '' and quoted == '' then return '' end
  return U.join({ (tr('in reply to') .. ' ' .. author):match('^%s*(.-)%s*$'), quoted }, ': ')
end

function READ.previewOf(r, alone)
  local title = READ.textIn(r, 'title')
  local is_address = title:find('^https?://') or title:find('^www%.')
  local named
  if title ~= '' and not is_address then
    named = title
  elseif alone then
    named = U.present(READ.textIn(r, 'url')) or title
  end
  if not U.present(named) then return '' end
  return tr(READ.first(r, 'play_button') and 'video link' or 'link') .. ': ' .. named
end

function READ.bubbleTextOf(r)
  local main = READ.mainOf(r) or r.node
  local texts, seen = {}, {}
  for _, item in ipairs(main:findAll({}, C.MAX_BUBBLE_ITEMS)) do
    if #texts >= C.MAX_BUBBLE_TEXTS then break end
    if item ~= main and not C.SKIP_IDS[U.shortId(item)] then
      local own = U.clean(U.present(item.contentDescription) or item.text)
      if own ~= '' and not seen[own] then
        seen[own] = true
        texts[#texts + 1] = own
      end
    end
  end
  return table.concat(texts, ', ')
end

function READ.reactionsOf(r)
  local reactions = {}
  for _, reaction in ipairs(READ.allOf(r, 'reaction_bubble_emoji_text', C.MAX_REACTIONS)) do
    reactions[#reactions + 1] = U.clean(reaction.text)
  end
  if #reactions == 0 then return '' end
  return tr('reactions') .. ' ' .. table.concat(reactions, ' ')
end

function READ.describe(r)
  local voice = READ.voiceOf(r)
  local poll = not voice and READ.pollOf(r) or nil
  local body
  local isPlainText = false
  if voice then
    body = voice.body
  elseif poll then
    body = poll.body
  else
    local msgText = U.present(READ.textIn(r, 'message_text'))
    local text = msgText or READ.textIn(r, 'caption')
    local mediaPrefix = U.present(READ.documentOf(r)) or READ.photoOf(r)
    body = U.join({ mediaPrefix, text }, ', ')
    isPlainText = (msgText ~= nil and mediaPrefix == '')
  end
  local notices = {}
  for _, info in ipairs(READ.allOf(r, 'info', C.MAX_NOTICES)) do
    notices[#notices + 1] = U.clean(info.text)
  end
  local preview = READ.previewOf(r, body == '')
  local other = (body == '' and preview == '') and READ.bubbleTextOf(r) or ''
  if body == '' and preview == '' and other == '' then
    return #notices > 0 and U.dedupeSpokenText(table.concat(notices, ', '), false) or nil
  end
  local status = READ.first(r, 'status')
  local time = (voice and U.present(voice.time)) or READ.textIn(r, 'date')
  local state = U.clean((voice and U.present(voice.state)) or (status and status.contentDescription) or '')

  local primaryContent = U.present(body) or U.present(preview) or other
  if not isPlainText and U.present(state) and U.present(primaryContent) then
    local lowerPrimary = string.lower(primaryContent)
    local lowerState = string.lower(state)
    if lowerPrimary == lowerState
      or lowerPrimary:sub(-(#lowerState + 2)) == (', ' .. lowerState)
      or string.find(lowerPrimary, ', ' .. lowerState .. ',', 1, true) then
      state = ''
    end
  end

  local parts = table.pack(
    READ.senderOf(r),
    primaryContent,
    voice and READ.elapsedOf(r),
    READ.first(r, 'edit_label') and tr('edited'),
    body ~= '' and preview,
    READ.replyOf(r),
    READ.reactionsOf(r),
    U.join({ time, U.present(state), READ.textIn(r, 'conversation_row_date_divider') }, ', ')
  )
  for _, notice in ipairs(notices) do
    parts.n = parts.n + 1
    parts[parts.n] = notice
  end
  return U.dedupeSpokenText(U.join(parts, ', '), isPlainText)
end

-- ============================================================================
-- Async, Timeout-Safe Multi-Stage Read More Expansion Engine (RM)
-- ============================================================================

function RM.isExpandingActive()
  if not RM.isExpanding then return false end
  if sf.clock() >= RM.expandingUntil then
    RM.isExpanding = false
    RM.expandingPrefix = ''
    return false
  end
  return true
end

function RM.cancelExpansion()
  RM.jobId = RM.jobId + 1
  RM.isExpanding = false
  RM.expandingUntil = 0
  RM.expandingPrefix = ''
end

function RM.isReadMoreLabel(str)
  local l = string.lower(U.clean(str or ''))
  if l == '' or #l > 36 then return false end
  if l == 'read more' or l == '... read more' or l == '\226\128\166 read more' then
    return true
  end
  return string.find(l, '^read more[%s%.]*$') ~= nil
    or string.find(l, '^read more%s*\226\128\166?$') ~= nil
    or string.find(l, '^[%.%s]+read more[%s%.]*$') ~= nil
    or string.find(l, '^\226\128\166%s*read more[%s%.]*$') ~= nil
end

function RM.hasInlineReadMore(str)
  local l = string.lower(U.clean(str or ''))
  if #l < 10 then return false end
  return string.find(l, '%.%.%.%s*read more[%s%.]*$') ~= nil
    or string.find(l, '\226\128\166%s*read more[%s%.]*$') ~= nil
    or string.find(l, '\n%s*read more[%s%.]*$') ~= nil
    or string.find(l, '%s+read more[%s%.]*$') ~= nil
end

function RM.rowPrefix(r)
  if not r then return '' end
  local raw = READ.textIn(r, 'message_text')
  if raw == '' then raw = READ.textIn(r, 'caption') end
  return raw:sub(1, 32)
end

function RM.textLength(r)
  if not r then return 0 end
  return #READ.textIn(r, 'message_text') + #READ.textIn(r, 'caption')
end

function RM.findTarget(r)
  if not r then return nil end

  for _, it in ipairs(r.items) do
    if it and it ~= r.node then
      local sid = U.shortId(it)
      if sid == 'read_more' or string.find(sid, 'read_more', 1, true) then
        return { kind = 'node', node = it }
      end
      if sid ~= 'message_text' and sid ~= 'caption' then
        if RM.isReadMoreLabel(it.contentDescription) or RM.isReadMoreLabel(it.text) then
          return { kind = 'node', node = it }
        end
      end
    end
  end

  local actionCandidates = {
    READ.first(r, 'message_text'),
    READ.first(r, 'caption'),
    READ.first(r, 'main_layout'),
    r.node,
  }
  for _, cand in ipairs(actionCandidates) do
    if cand then
      local act = U.findNativeAction(cand, { 'read more' })
      if act then
        return { kind = 'action', node = cand, action = act }
      end
    end
  end

  for _, tn in ipairs({ READ.first(r, 'message_text'), READ.first(r, 'caption') }) do
    if tn and (RM.hasInlineReadMore(tn.text) or RM.hasInlineReadMore(tn.contentDescription)) then
      return { kind = 'inline_span', node = tn }
    end
  end

  return nil
end

function RM.findTargetFast(row)
  if not row then return nil end

  local byDesc = U.safeFind(row, { contentDescription = 'Read more' })
  if byDesc and byDesc ~= row then return { kind = 'node', node = byDesc } end

  local byId = U.safeFind(row, { id = 'read_more' })
  if byId and byId ~= row then return { kind = 'node', node = byId } end

  local byText = U.safeFind(row, { text = 'Read more' })
  if byText and byText ~= row then return { kind = 'node', node = byText } end

  local tn = U.safeFind(row, { id = 'message_text' }) or U.safeFind(row, { id = 'caption' })
  if tn then
    local act = U.findNativeAction(tn, { 'read more' })
    if act then return { kind = 'action', node = tn, action = act } end
    if RM.hasInlineReadMore(tn.text) or RM.hasInlineReadMore(tn.contentDescription) then
      return { kind = 'inline_span', node = tn }
    end
  end

  return nil
end

function RM.getListViewport(list)
  local l = list or U.findInActiveWindow(C.ID.messageList)
  if not l or type(l.bounds) ~= 'table' then return nil, nil end
  local b = l.bounds
  local top = b.top or b.y
  local bottom = b.bottom or (b.y and b.height and (b.y + b.height))
  return top, bottom
end

function RM.isSafeToTapPoint(x, y, list)
  if type(x) ~= 'number' or type(y) ~= 'number' then return false end
  local top, bottom = RM.getListViewport(list)
  if type(top) == 'number' and type(bottom) == 'number' then
    return y >= (top + 6) and y <= (bottom - 6)
  end
  return true
end

function RM.ensureBottomVisible(node, list)
  if not node or type(node.bounds) ~= 'table' then return false end
  local nb = node.bounds
  local nBottom = nb.bottom or (nb.y and nb.height and (nb.y + nb.height))
  local lTop, lBottom = RM.getListViewport(list)
  if type(nBottom) ~= 'number' or type(lBottom) ~= 'number' or type(lTop) ~= 'number' then
    return false
  end
  if nBottom <= (lBottom - 8) then return false end

  local l = list or U.findInActiveWindow(C.ID.messageList)
  if not l then return false end

  local ok, res = pcall(function() return l:scrollForward() end)
  if ok and res ~= false then return true end

  if type(l.bounds) == 'table' and sf.touch and type(sf.touch.swipe) == 'function' then
    local lb = l.bounds
    local left = lb.left or lb.x
    local right = lb.right or (lb.x and lb.width and (lb.x + lb.width))
    if left and right then
      local cx = math.floor((left + right) / 2)
      local height = lBottom - lTop
      local lowY = math.floor(lTop + height * 0.72)
      local highY = math.floor(lTop + height * 0.38)
      pcall(function() sf.touch.swipe(cx, lowY, cx, highY, 200) end)
      return true
    end
  end

  return false
end

function RM.isFocusedOnPrefix(prefix)
  if not prefix or prefix == '' then return false end
  local foc = U.fastMessageRow(sf.screen.focused())
  if not foc then return false end
  local tn = U.safeFind(foc, { id = 'message_text' }) or U.safeFind(foc, { id = 'caption' })
  local txt = U.clean(tn and tn.text or '')
  return txt ~= '' and txt:sub(1, #prefix) == prefix
end

function RM.refreshRow(row, list, beforePrefix)
  local refreshed = nil
  if row then
    local ok, res = pcall(function() return row:refresh() end)
    if ok and res then refreshed = res end
  end

  if refreshed then
    local tn = U.safeFind(refreshed, { id = 'message_text' }) or U.safeFind(refreshed, { id = 'caption' })
    if tn then
      if not beforePrefix or beforePrefix == '' then return refreshed end
      local txt = U.clean(tn.text or '')
      if txt == '' or txt:sub(1, #beforePrefix) == beforePrefix then return refreshed end
    end
  end

  local foc = U.fastMessageRow(sf.screen.focused())
  if foc and beforePrefix and beforePrefix ~= '' then
    local tn = U.safeFind(foc, { id = 'message_text' }) or U.safeFind(foc, { id = 'caption' })
    local txt = U.clean(tn and tn.text or '')
    if txt:sub(1, #beforePrefix) == beforePrefix then return foc end
  end

  local freshList = U.findInActiveWindow(C.ID.messageList) or list
  if freshList and beforePrefix and beforePrefix ~= '' then
    local okC, children = pcall(function() return freshList:children() end)
    if okC and type(children) == 'table' then
      for i = #children, 1, -1 do
        local child = children[i]
        if U.isMessageRowId(U.shortId(child)) then
          local tn = U.safeFind(child, { id = 'message_text' }) or U.safeFind(child, { id = 'caption' })
          local txt = U.clean(tn and tn.text or '')
          if txt:sub(1, #beforePrefix) == beforePrefix then return child end
        end
      end
    end
  end

  return refreshed or row
end

function RM.fireTarget(target, row, list, stage)
  if not target or not target.node then return end

  if target.kind == 'action' then
    U.triggerNativeAction(target.node, target.action)
    if stage >= 2 then pcall(function() target.node:click() end) end
    return
  end

  if target.kind == 'node' then
    local n = target.node
    if stage == 1 then
      local ok, res = pcall(function() return n:click() end)
      if not ok or res == false then
        local clickable = U.clickableOrSelf(n)
        if clickable and clickable ~= n and clickable ~= row then
          pcall(function() clickable:click() end)
        end
      end
    elseif stage == 2 then
      pcall(function() n:tap() end)
    elseif stage == 3 then
      local cx, cy = U.getBoundsCenter(n)
      if cx and cy and sf.touch and type(sf.touch.tap) == 'function' and RM.isSafeToTapPoint(cx, cy, list) then
        pcall(function() sf.touch.tap(cx, cy) end)
      else
        pcall(function() n:click() end)
      end
    else
      pcall(function() n:click() end)
      local cx, cy = U.getBoundsCenter(n)
      if cx and cy and sf.touch and type(sf.touch.tap) == 'function' and RM.isSafeToTapPoint(cx, cy, list) then
        pcall(function() sf.touch.tap(cx, cy) end)
      end
    end
    return
  end

  if target.kind == 'inline_span' then
    local n = target.node
    if stage == 1 then
      pcall(function() n:click() end)
      return
    end

    local b = n.bounds
    if type(b) == 'table' and sf.touch and type(sf.touch.tap) == 'function' then
      local left = b.left or b.x
      local right = b.right or (b.x and b.width and (b.x + b.width))
      local top = b.top or b.y
      local bottom = b.bottom or (b.y and b.height and (b.y + b.height))
      if left and right and top and bottom then
        local w = right - left
        local h = bottom - top
        local lTop, lBottom = RM.getListViewport(list)
        local safeBottom = bottom
        if type(lBottom) == 'number' and safeBottom > (lBottom - 8) then
          safeBottom = lBottom - 8
        end
        local tapY = math.floor(safeBottom - math.min(18, math.max(8, h * 0.08)))
        if type(lTop) == 'number' and tapY < (lTop + 8) then
          tapY = lTop + 8
        end

        local tapX = nil
        if stage == 2 then
          tapX = math.floor(left + math.min(120, math.max(24, w * 0.22)))
        elseif stage == 3 then
          tapX = math.floor(left + (w * 0.50))
        elseif stage == 4 then
          tapX = math.floor(right - math.min(90, math.max(28, w * 0.22)))
        else
          tapY = math.max(top + 8, math.floor(safeBottom - math.min(42, math.max(24, h * 0.16))))
          tapX = math.floor(left + (w * 0.35))
        end

        if tapX and RM.isSafeToTapPoint(tapX, tapY, list) then
          pcall(function() sf.touch.tap(tapX, tapY) end)
        else
          pcall(function() n:tap() end)
        end
      end
    else
      pcall(function() n:tap() end)
    end
  end
end

function RM.expand(row, list, target, count)
  local freshList = U.findInActiveWindow(C.ID.messageList) or list
  local rInit = READ.readRow(row, freshList)
  local beforePrefix = RM.rowPrefix(rInit)

  RM.jobId = RM.jobId + 1
  local myJob = RM.jobId

  RM.isExpanding = true
  RM.expandingUntil = sf.clock() + 14000
  RM.expandingPrefix = beforePrefix

  local state = {
    row = row,
    list = freshList,
    rFinal = rInit,
    target = target,
    beforeLen = RM.textLength(rInit),
    beforePrefix = beforePrefix,
    count = count,
    expansionsDone = 0,
    stage = 1,
    scrolledThisStage = false,
  }

  local function finish(shouldSpeak)
    if RM.jobId ~= myJob then return end
    RM.isExpanding = false
    RM.expandingUntil = 0
    RM.expandingPrefix = ''

    if shouldSpeak then
      local stillHere = (state.count == S.focusCount) or RM.isFocusedOnPrefix(state.beforePrefix)
      if stillHere and sf.clock() >= S.suppressUntil then
        local text = READ.describe(state.rFinal)
        if U.present(text) then
          sf.speak(text, { interrupt = true })
        end
      end
    end
  end

  local function runStep()
    if RM.jobId ~= myJob then return end

    if state.count ~= S.focusCount and not RM.isFocusedOnPrefix(state.beforePrefix) then
      finish(false)
      return
    end

    if not state.target or state.expansionsDone >= RM.maxExpansions then
      finish(true)
      return
    end

    RM.expandingUntil = sf.clock() + 4000

    if state.stage >= 2 and not state.scrolledThisStage and state.target.node then
      if RM.ensureBottomVisible(state.target.node, state.list) then
        state.scrolledThisStage = true
        sf.setTimeout(function()
          if RM.jobId ~= myJob then return end
          state.list = U.findInActiveWindow(C.ID.messageList) or state.list
          state.row = RM.refreshRow(state.row, state.list, state.beforePrefix)
          state.rFinal = READ.readRow(state.row, state.list)
          state.target = RM.findTarget(state.rFinal)
          runStep()
        end, 260)
        return
      end
    end

    pcall(function() RM.fireTarget(state.target, state.row, state.list, state.stage) end)

    local delay = state.stage == 1 and 200 or 260
    sf.setTimeout(function()
      if RM.jobId ~= myJob then return end

      if state.count ~= S.focusCount and not RM.isFocusedOnPrefix(state.beforePrefix) then
        finish(false)
        return
      end

      state.list = U.findInActiveWindow(C.ID.messageList) or state.list
      state.row = RM.refreshRow(state.row, state.list, state.beforePrefix)
      state.rFinal = READ.readRow(state.row, state.list)
      local newLen = RM.textLength(state.rFinal)
      local nextTarget = RM.findTarget(state.rFinal)

      if not nextTarget then
        finish(true)
        return
      end

      if newLen > state.beforeLen + 10 then
        state.beforeLen = newLen
        state.expansionsDone = state.expansionsDone + 1
        state.stage = 1
        state.scrolledThisStage = false
        state.target = nextTarget
        runStep()
        return
      end

      state.target = nextTarget
      state.stage = state.stage + 1
      if state.stage > RM.maxStagesPerChunk then
        finish(true)
        return
      end
      runStep()
    end, delay)
  end

  if type(sf.setTimeout) == 'function' then
    sf.setTimeout(runStep, 0)
  else
    finish(true)
  end
end

function RM.autoExpandIncoming()
  if not S.expandLong or not RM.autoIncoming then return end
  if RM.isExpandingActive() or sf.clock() < S.suppressUntil then return end

  local startAt = sf.clock()

  if U.findInActiveWindow('entry') == nil and U.findInActiveWindow(C.ID.voiceButton) == nil then
    return
  end
  if U.findInActiveWindow(C.ID.pauseResumeButton) ~= nil
    or U.findInActiveWindow(C.ID.actionModeBar) ~= nil
    or U.findInActiveWindow('design_bottom_sheet') ~= nil then
    return
  end

  local list = U.findInActiveWindow(C.ID.messageList)
  if not list then return end

  local okC, children = pcall(function() return list:children() end)
  if not okC or type(children) ~= 'table' or #children == 0 then return end

  if startAt - RM.bgCleanAt > 30000 then
    RM.bgCleanAt = startAt
    for k, ts in pairs(RM.bgTried) do
      if startAt - ts > 15000 then RM.bgTried[k] = nil end
    end
  end

  local startIdx = math.max(1, #children - 2)
  for i = #children, startIdx, -1 do
    if (sf.clock() - startAt) > RM.bgMaxBudgetMs then break end
    local row = children[i]
    if row and U.isMessageRowId(U.shortId(row)) then
      local target = RM.findTargetFast(row)
      if target then
        local sig = AUDIO.rowSignature(row)
        if sig ~= '' and (not RM.bgTried[sig] or (startAt - RM.bgTried[sig] > 12000)) then
          RM.bgTried[sig] = startAt
          if target.kind == 'action' then
            U.triggerNativeAction(target.node, target.action)
          elseif target.kind == 'node' then
            local ok, res = pcall(function() return target.node:click() end)
            if not ok or res == false then
              local clickable = U.clickableOrSelf(target.node)
              if clickable and clickable ~= target.node and clickable ~= row then
                pcall(function() clickable:click() end)
              end
            end
          elseif target.kind == 'inline_span' then
            pcall(function() target.node:click() end)
          end
        end
      end
    end
  end
end

function READ.sayRow(item, fallback, count)
  if sf.clock() < S.suppressUntil then return end

  local freshItem = item
  local okRef, refreshed = pcall(function() return item:refresh() end)
  if okRef and refreshed then freshItem = refreshed end

  local list = READ.listOf(freshItem) or READ.listOf(item)
  local r = list and READ.readRow(freshItem, list)

  if RM.isExpandingActive() and r and RM.expandingPrefix ~= '' and RM.rowPrefix(r) == RM.expandingPrefix then
    return
  end

  local read_more = r and S.expandLong and RM.findTarget(r)
  if read_more then
    RM.expand(freshItem, list, read_more, count)
    return
  end

  local text = r and READ.describe(r) or U.dedupeSpokenText(fallback, false)
  if count == S.focusCount and U.present(text) and sf.clock() >= S.suppressUntil then
    sf.speak(text, { interrupt = true })
  end
end

function READ.handleRowFocus(item, fallback, count)
  if sf.clock() < S.suppressUntil then return end

  if S.autoPlayOnSkip and U.isVoiceOrAudioRow(item) and not AUDIO.isRowPlaying(item) then
    if AUDIO.isAnyOtherPlaying(item) then
      sf.sleep(160)
      if count ~= S.focusCount or sf.clock() < S.suppressUntil then return end
      if AUDIO.isAnyOtherPlaying(item) and AUDIO.playRow(item, true) then
        S.lastSkippedAudioSig = AUDIO.rowSignature(item)
        S.lastSkippedAudioTime = sf.clock()
        local bar = U.safeFind(item, { id = 'audio_seekbar' })
        if bar and bar.bounds then
          S.cachedAudioBounds = bar.bounds
          S.cachedAudioTime = sf.clock()
        end
        return
      end
    end
  end

  READ.sayRow(item, fallback, count)
end

-- ============================================================================
-- Voice Recording Actions (REC)
-- ============================================================================

function REC.runMethod(method, voiceBtn)
  if method == 'tap' then
    local ok, err = pcall(function() voiceBtn:tap() end)
    if ok and U.recordingOpened(550) then return true, nil end
    return false, ok and nil or tostring(err)
  end

  local cx, cy = U.getBoundsCenter(voiceBtn)
  if not cx or not cy or not sf.touch then return false, nil end

  if method == 'coordTap' and type(sf.touch.tap) == 'function' then
    local ok, err = pcall(function() sf.touch.tap(cx, cy) end)
    if ok and U.recordingOpened(550) then return true, nil end
    return false, ok and nil or tostring(err)
  end

  if method == 'swipe' and type(sf.touch.swipe) == 'function' then
    local targetY = math.max(80, cy - 380)
    local ok, err = pcall(function() sf.touch.swipe(cx, cy, cx, targetY, 650) end)
    if not ok then
      ok, err = pcall(function() sf.touch.swipe(cx, cy, cx, targetY) end)
    end
    if ok and U.recordingOpened(700) then return true, nil end
    return false, ok and nil or tostring(err)
  end

  return false, nil
end

function REC.start()
  local voiceBtn = U.findInActiveWindow(C.ID.voiceButton)
  if not voiceBtn then
    if U.findInActiveWindow(C.ID.pauseResumeButton) then
      U.say('Recording is already open')
    else
      sf.playSound('beep')
      U.say('Voice button not found')
    end
    return
  end

  U.muteForRecording(C.RECORD_MUTE_MS)

  local methods = { 'tap', 'coordTap', 'swipe' }
  if S.cachedRecordMethod then
    methods = { S.cachedRecordMethod }
    for _, m in ipairs({ 'tap', 'coordTap', 'swipe' }) do
      if m ~= S.cachedRecordMethod then methods[#methods + 1] = m end
    end
  end

  local lastErr = nil
  for _, method in ipairs(methods) do
    local ok, err = REC.runMethod(method, voiceBtn)
    if ok then
      S.cachedRecordMethod = method
      U.stopSpeechNow()
      return
    end
    if err then lastErr = err end
  end

  U.unmuteFeedback()
  sf.playSound('beep')
  U.say(lastErr and ('Could not start recording. ' .. lastErr) or 'Could not start recording')
end

function REC.pause()
  U.unmuteFeedback()
  local btn = U.findInActiveWindow(C.ID.pauseResumeButton)
  if not btn then
    sf.playSound('beep')
    U.say('No active recording')
    return
  end
  if U.isDraftPaused() then U.say('Already paused') return end
  btn:click()
  U.say('Paused')
end

function REC.resume()
  local btn = U.findInActiveWindow(C.ID.pauseResumeButton)
  if not btn then
    sf.playSound('beep')
    U.say('No paused recording')
    return
  end
  if not U.isDraftPaused() then U.say('Already recording') return end
  U.muteForRecording(C.RECORD_MUTE_MS)
  btn:click()
  U.stopSpeechNow()
end

function REC.togglePauseResume()
  local btn = U.findInActiveWindow(C.ID.pauseResumeButton)
  if not btn then
    sf.playSound('beep')
    U.say('No active recording')
    return
  end
  if U.isDraftPaused() then
    U.muteForRecording(C.RECORD_MUTE_MS)
    btn:click()
    U.stopSpeechNow()
  else
    U.unmuteFeedback()
    btn:click()
    U.say('Paused')
  end
end

function REC.preview()
  U.unmuteFeedback()
  local playBtn = U.findInActiveWindow(C.ID.previewPlayButton)
  if playBtn then
    local currentLabel = string.lower(U.itemLabel(playBtn))
    playBtn:click()
    if currentLabel ~= 'play' then U.say('Preview paused') end
    return
  end

  local pauseBtn = U.findInActiveWindow(C.ID.pauseResumeButton)
  if pauseBtn and not U.isDraftPaused() then
    pauseBtn:click()
    local readyPlay = U.waitFor(function() return U.findInActiveWindow(C.ID.previewPlayButton) end, 1000)
    if readyPlay then
      readyPlay:click()
    else
      sf.playSound('beep')
      U.say('Paused. Run preview again to listen')
    end
    return
  end

  sf.playSound('beep')
  U.say('No voice draft to preview')
end

function REC.send()
  U.unmuteFeedback()
  local btn = U.findInActiveWindow(C.ID.sendDraftButton)
  if btn then
    btn:click()
    U.say('Voice message sent')
  else
    sf.playSound('beep')
    U.say('Send button not found')
  end
end

function REC.discard()
  U.unmuteFeedback()
  local btn = U.findInActiveWindow(C.ID.discardDraftButton)
  if btn then
    btn:click()
    U.say('Voice message discarded')
  else
    sf.playSound('beep')
    U.say('Discard button not found')
  end
end

-- ============================================================================
-- Message Operations: Selection, View Contact, Reply, Forward, Share, Info (MSG)
-- ============================================================================

function MSG.runSelectMethod(method, row, bubble)
  if method == 'longPress' then
    local ok, err = pcall(function() bubble:longPress() end)
    if ok and U.selectionOpened(650) then return true, nil end
    return false, ok and nil or tostring(err)
  end

  if method == 'longClick' then
    local ok, err = pcall(function() row:longClick() end)
    if ok and U.selectionOpened(650) then return true, nil end
    return false, ok and nil or tostring(err)
  end

  if method == 'coordLongPress' then
    local cx, cy = U.getBoundsCenter(bubble)
    if cx and cy and sf.touch and type(sf.touch.longPress) == 'function' then
      local ok, err = pcall(function() sf.touch.longPress(cx, cy) end)
      if ok and U.selectionOpened(650) then return true, nil end
      return false, ok and nil or tostring(err)
    end
  end

  return false, nil
end

function MSG.selectRow(row)
  local bubble = U.safeFind(row, { id = C.ID.messageBubble }) or row
  local methods = { 'longPress', 'longClick', 'coordLongPress' }
  if S.cachedSelectMethod then
    methods = { S.cachedSelectMethod }
    for _, m in ipairs({ 'longPress', 'longClick', 'coordLongPress' }) do
      if m ~= S.cachedSelectMethod then methods[#methods + 1] = m end
    end
  end

  local lastErr = nil
  for _, method in ipairs(methods) do
    local ok, err = MSG.runSelectMethod(method, row, bubble)
    if ok then
      S.cachedSelectMethod = method
      return true, nil
    end
    if err then lastErr = err end
  end

  return false, lastErr
end

function MSG.ensureSelected(targetNode)
  U.unmuteFeedback()
  local actionBar = U.findInActiveWindow(C.ID.actionModeBar)
  if actionBar then return actionBar end

  local row = U.fastMessageRow(targetNode or sf.screen.focused()) or U.findMessageRow(targetNode or sf.screen.focused())
  if not row then
    sf.playSound('beep')
    U.say('Focus a WhatsApp message first')
    return nil
  end

  local selected, err = MSG.selectRow(row)
  if not selected then
    sf.playSound('beep')
    U.say(err and ('Could not select message. ' .. err) or 'Could not select message')
    return nil
  end

  sf.sleep(60)
  actionBar = U.findInActiveWindow(C.ID.actionModeBar)
  if not actionBar then
    sf.playSound('beep')
    U.say('Message selection bar did not open')
    return nil
  end

  return actionBar
end

function MSG.startSelection(targetNode)
  U.unmuteFeedback()
  if U.findInActiveWindow(C.ID.actionModeBar) then
    U.say('Selection mode is already active')
    return
  end
  if MSG.ensureSelected(targetNode) then
    U.say('Selection mode started')
  end
end

function MSG.viewContact(targetNode)
  U.unmuteFeedback()
  local row = U.fastMessageRow(targetNode or sf.screen.focused()) or U.findMessageRow(targetNode or sf.screen.focused())

  local function contactOpened()
    return U.findInActiveWindow(C.ID.messageList) == nil
      or U.findAcrossWindows('design_bottom_sheet', true) ~= nil
      or U.findAcrossWindows('alertTitle', true) ~= nil
  end

  if row then
    local act = U.findNativeAction(row, C.VIEW_CONTACT_PATTERNS)
    if act and U.triggerNativeAction(row, act) and U.waitFor(contactOpened, 700) then
      return
    end

    for _, sid in ipairs({ 'contact_photo_view', 'group_profile_pic', 'group_profile_initials', 'name_in_group', 'name_in_group_tv' }) do
      local node = U.safeFind(row, { id = sid })
      if node and node.visible then
        local clickable = U.clickableOrSelf(node)
        if clickable ~= row and U.activateItem(clickable, contactOpened, 700, false) then
          return
        end
      end
    end
  end

  for _, hid in ipairs({ 'conversation_contact_name', 'conversation_contact', 'conversation_contact_photo' }) do
    local header = U.findInActiveWindow(hid)
    if header and U.activateItem(U.clickableOrSelf(header), contactOpened, 800, false) then
      return
    end
  end

  local moreBtn = CHAT.findToolbarMoreOptions()
  if moreBtn then
    local menuOpened = U.activateItem(moreBtn, function()
      return CHAT.findPopupMenuItem(C.VIEW_CONTACT_LABELS) ~= nil
    end, 800, false)
    if menuOpened then
      local item = CHAT.findPopupMenuItem(C.VIEW_CONTACT_LABELS)
      if item and U.activateItem(item, contactOpened, 800, false) then
        return
      end
    end
  end

  sf.playSound('beep')
  U.say('Could not open contact info')
end

function MSG.findMoreOptions(actionBar)
  if actionBar then
    local byId = U.safeFind(actionBar, { id = C.ID.moreOptions })
    if byId and byId.visible then return byId end

    local items = U.safeFindAll(actionBar, { clickable = true }, 25)
    if type(items) == 'table' then
      for _, item in ipairs(items) do
        if item.visible then
          local sid = U.shortId(item)
          local lbl = string.lower(U.itemLabel(item))
          if sid == C.ID.moreOptions or lbl == 'more options' or string.find(lbl, 'more options', 1, true) then
            return item
          end
        end
      end
    end
  end

  local overflows = U.safeFindAll(sf.screen, { id = C.ID.moreOptions }, 10)
  if type(overflows) == 'table' then
    for _, item in ipairs(overflows) do
      if item.visible then
        local p = item:parent()
        if p and U.shortId(p) == C.ID.actionModeBar then return item end
      end
    end
    for i = #overflows, 1, -1 do
      if overflows[i].visible then return overflows[i] end
    end
  end

  return nil
end

function MSG.findShareOption(container)
  if container then
    local byId = U.safeFind(container, { id = C.ID.shareMenuItem })
    if byId and byId.visible then return U.clickableOrSelf(byId) end
    return U.findNodeByLabels(C.SHARE_LABELS, container, true)
  end
  return U.findAcrossWindows(C.ID.shareMenuItem) or U.findNodeByLabels(C.SHARE_LABELS, nil, true)
end

function MSG.findForwardOption(container)
  if container then
    for _, id in ipairs(C.FORWARD_IDS) do
      local found = U.safeFind(container, { id = id })
      if found and found.visible then return U.clickableOrSelf(found) end
    end
    return U.findNodeByLabels(C.FORWARD_LABELS, container, true)
  end

  for _, id in ipairs(C.FORWARD_IDS) do
    local found = U.findAcrossWindows(id)
    if found then return U.clickableOrSelf(found) end
  end
  return U.findNodeByLabels(C.FORWARD_LABELS, nil, true)
end

function MSG.findInfoOption(container)
  if container then
    for _, id in ipairs(C.INFO_IDS) do
      local found = U.safeFind(container, { id = id })
      if found and found.visible then return U.clickableOrSelf(found) end
    end
    return U.findNodeByLabels(C.INFO_LABELS, container, true)
  end

  for _, id in ipairs(C.INFO_IDS) do
    local found = U.findAcrossWindows(id)
    if found then return U.clickableOrSelf(found) end
  end
  return U.findNodeByLabels(C.INFO_LABELS, nil, true)
end

function MSG.isPopupOpen()
  return U.findAcrossWindows(C.ID.popupItemTitle) ~= nil
    or U.findAcrossWindows(C.ID.shareMenuItem) ~= nil
    or MSG.findInfoOption() ~= nil
    or MSG.findForwardOption() ~= nil
end

function MSG.share(targetNode)
  local actionBar = MSG.ensureSelected(targetNode)
  if not actionBar then return end

  local shareBtn = MSG.findShareOption(actionBar)
  if not shareBtn then
    local moreBtn = MSG.findMoreOptions(actionBar)
    if not moreBtn then
      sf.playSound('beep')
      U.say('More options button not found')
      return
    end
    local opened = U.activateItem(moreBtn, function()
      return MSG.findShareOption() ~= nil or MSG.isPopupOpen()
    end, 650, true)
    if not opened then
      sf.playSound('beep')
      U.say('More options menu did not open')
      return
    end
    shareBtn = MSG.findShareOption()
  end

  if not shareBtn then
    sf.playSound('beep')
    U.say('Share is not available for this message')
    return
  end

  U.activateItem(shareBtn, function() return MSG.findShareOption() == nil end, 700, true)
end

function MSG.shareToGemini(targetNode)
  local actionBar = MSG.ensureSelected(targetNode)
  if not actionBar then return end

  local shareBtn = MSG.findShareOption(actionBar)
  if not shareBtn then
    local moreBtn = MSG.findMoreOptions(actionBar)
    if not moreBtn then
      sf.playSound('beep')
      U.say('More options button not found')
      return
    end
    local opened = U.activateItem(moreBtn, function()
      return MSG.findShareOption() ~= nil or MSG.isPopupOpen()
    end, 650, true)
    if not opened then
      sf.playSound('beep')
      U.say('More options menu did not open')
      return
    end
    shareBtn = MSG.findShareOption()
  end

  if not shareBtn then
    sf.playSound('beep')
    U.say('Share option not found')
    return
  end

  U.activateItem(shareBtn, function()
    return U.findNodeByLabels(C.GEMINI_LABELS, nil, false) ~= nil or MSG.findShareOption() == nil
  end, 700, true)

  local geminiBtn = U.waitFor(function()
    return U.findNodeByLabels(C.GEMINI_LABELS, nil, false)
  end, 2000)

  if geminiBtn then
    U.activateItem(geminiBtn, nil, 400, true)
    U.say('Sharing to Gemini')
  else
    U.say('Share menu opened, choose Gemini')
  end
end

function MSG.reply(targetNode)
  local actionBar = MSG.ensureSelected(targetNode)
  if not actionBar then return end

  local replyBtn = U.findNodeByLabels(C.REPLY_LABELS, actionBar, true)
  if not replyBtn then
    local moreBtn = MSG.findMoreOptions(actionBar)
    if moreBtn and U.activateItem(moreBtn, MSG.isPopupOpen, 650, true) then
      replyBtn = U.findNodeByLabels(C.REPLY_LABELS, nil, true)
    end
  end

  if not replyBtn then
    sf.playSound('beep')
    U.say('Reply option not found')
    return
  end

  local done = U.activateItem(replyBtn, function()
    return U.findInActiveWindow(C.ID.actionModeBar) == nil
  end, 700, true)

  if done then
    U.say('Reply ready')
  else
    sf.playSound('beep')
    U.say('Could not activate Reply')
  end
end

function MSG.forward(targetNode)
  local actionBar = MSG.ensureSelected(targetNode)
  if not actionBar then return end

  local fwdBtn = MSG.findForwardOption(actionBar)
  if not fwdBtn then
    local moreBtn = MSG.findMoreOptions(actionBar)
    if moreBtn and U.activateItem(moreBtn, MSG.isPopupOpen, 650, true) then
      fwdBtn = MSG.findForwardOption()
    end
  end

  if not fwdBtn then
    sf.playSound('beep')
    U.say('Forward option not found')
    return
  end

  local done = U.activateItem(fwdBtn, function()
    return U.findInActiveWindow(C.ID.actionModeBar) == nil
  end, 700, true)

  if done then
    U.say('Select contact to forward')
  else
    sf.playSound('beep')
    U.say('Could not activate Forward')
  end
end

function MSG.info(targetNode)
  local actionBar = MSG.ensureSelected(targetNode)
  if not actionBar then return end

  local infoBtn = MSG.findInfoOption(actionBar)
  if not infoBtn then
    local moreBtn = MSG.findMoreOptions(actionBar)
    if not moreBtn then
      sf.playSound('beep')
      U.say('More options button not found')
      return
    end
    local opened = U.activateItem(moreBtn, MSG.isPopupOpen, 650, true)
    if not opened then
      sf.playSound('beep')
      U.say('More options menu did not open')
      return
    end
    infoBtn = MSG.findInfoOption()
  end

  if not infoBtn then
    sf.playSound('beep')
    U.say('Message info is only available for your own sent messages')
    return
  end

  U.activateItem(infoBtn, function()
    return U.findInActiveWindow(C.ID.actionModeBar) == nil
  end, 700, true)
end

-- ============================================================================
-- Reading Controls & Default Actions Menu Builders (CTRL)
-- ============================================================================

function CTRL.buildAudio(item)
  local row = U.fastMessageRow(item)
  if not row or not U.isVoiceOrAudioRow(row) then return nil end

  local audioBar = U.safeFind(row, { id = 'audio_seekbar' })
  if audioBar and audioBar.bounds then
    S.cachedAudioBounds = audioBar.bounds
    S.cachedAudioTime = sf.clock()
  end

  local cfg = CFG.load()
  local actions = {}

  for _, slot in ipairs(cfg.audio) do
    if slot.enabled then
      if slot.key == 'next_audio' then
        actions[#actions + 1] = { title = 'Next voice/audio & play', run = function(target) AUDIO.skip(1, true, target or row) end }
      elseif slot.key == 'prev_audio' then
        actions[#actions + 1] = { title = 'Previous voice/audio & play', run = function(target) AUDIO.skip(-1, true, target or row) end }
      elseif slot.key == 'toggle_auto_play' then
        actions[#actions + 1] = {
          title = S.autoPlayOnSkip and 'Auto-play on swipe: On (Turn off)' or 'Auto-play on swipe: Off (Turn on)',
          run = function() U.toggleAutoPlayOnSkip() end,
        }
      elseif slot.key == 'seek_fwd' then
        actions[#actions + 1] = { title = 'Seek: Forward (+10%)', run = function(target) AUDIO.seekRelative(10, target or row) end }
      elseif slot.key == 'seek_rew' then
        actions[#actions + 1] = { title = 'Seek: Rewind (-10%)', run = function(target) AUDIO.seekRelative(-10, target or row) end }
      elseif slot.key == 'seek_jump' then
        actions[#actions + 1] = { title = 'Seek: Jump to position / %', run = function(target) AUDIO.openSeekDialog(target or row) end }
      elseif slot.key == 'audio_speed' then
        actions[#actions + 1] = { title = 'Playback speed (1x / 1.5x / 2x)', run = function(target) AUDIO.toggleSpeed(target or row) end }
      end
    end
  end

  return #actions > 0 and actions or nil
end

function CTRL.buildMessage(item)
  local row = U.fastMessageRow(item)
  if not row then return nil end

  local cfg = CFG.load()
  local actions = {}
  local outgoingChecked = nil
  local shareableChecked = nil
  local hasNativeViewContact = U.findNativeAction(row, C.VIEW_CONTACT_PATTERNS) ~= nil

  local function getOutgoing()
    if outgoingChecked == nil then outgoingChecked = U.isOutgoingFast(row) end
    return outgoingChecked
  end

  local function getShareable()
    if shareableChecked == nil then shareableChecked = U.isShareableRow(row) end
    return shareableChecked
  end

  for _, slot in ipairs(cfg.message) do
    if slot.enabled then
      if slot.key == 'reply' then
        actions[#actions + 1] = { title = 'Reply', run = function(target) MSG.reply(target or row) end }
      elseif slot.key == 'forward' then
        actions[#actions + 1] = { title = 'Forward', run = function(target) MSG.forward(target or row) end }
      elseif slot.key == 'view_contact' then
        if hasNativeViewContact or not getOutgoing() then
          actions[#actions + 1] = { title = 'View contact', run = function(target) MSG.viewContact(target or row) end }
        end
      elseif slot.key == 'select_mode' then
        actions[#actions + 1] = { title = 'Start selection mode', run = function(target) MSG.startSelection(target or row) end }
      elseif slot.key == 'info' then
        if getOutgoing() then
          actions[#actions + 1] = { title = 'Message info', run = function(target) MSG.info(target or row) end }
        end
      elseif slot.key == 'share' then
        if getShareable() then
          actions[#actions + 1] = { title = 'Share', run = function(target) MSG.share(target or row) end }
        end
      elseif slot.key == 'gemini' then
        actions[#actions + 1] = { title = 'Share to Gemini', run = function(target) MSG.shareToGemini(target or row) end }
      end
    end
  end

  if cfg.showCustomizerEntry then
    actions[#actions + 1] = { title = 'Customize menu order', run = function() CFG.openCustomizer() end }
  end

  return #actions > 0 and actions or nil
end

function CTRL.buildChat(item)
  if not item then return nil end

  local sid = U.shortId(item)
  if sid == C.ID.chatRow then return nil end

  local inChat = U.fastMessageRow(item) ~= nil or C.CONVERSATION_ANCHOR_IDS[sid] == true
  if not inChat then
    local okP, parent = pcall(function() return item:parent() end)
    if okP and parent and U.shortId(parent) == C.ID.chatRow then return nil end
    inChat = U.safeFind(sf.screen, { id = 'conversation_contact_name' }) ~= nil
  end
  if not inChat then return nil end

  local cfg = CFG.load()
  local actions = {}

  for _, slot in ipairs(cfg.chat) do
    if slot.enabled then
      if slot.key == 'toggle_hide_elements' then
        actions[#actions + 1] = {
          title = S.hideMessageElements and 'Message buttons: Hidden (Show)' or 'Message buttons: Shown (Hide)',
          run = function() U.toggleHideMessageElements() end,
        }
      elseif slot.key == 'clear_chat' then
        actions[#actions + 1] = { title = 'Clear Chat', run = function() CHAT.clearCurrent(false) end }
      elseif slot.key == 'clear_chat_direct' then
        actions[#actions + 1] = { title = 'Clear Chat Without Ask', run = function() CHAT.clearCurrent(true) end }
      end
    end
  end

  if cfg.showCustomizerEntry then
    actions[#actions + 1] = { title = 'Customize menu order', run = function() CFG.openCustomizer() end }
  end

  return #actions > 0 and actions or nil
end

function CTRL.clickLabel(item)
  for _, action in ipairs(item.actions or {}) do
    if action.id == C.ACTION_CLICK and action.label and action.label ~= '' and action.label ~= 'click' then
      return (U.clean(action.label):gsub('^%l', string.upper))
    end
  end
  return ''
end

function CTRL.titleOf(button, downloading)
  local id = U.shortId(button)
  if C.SKIPPED_BUTTONS[id] then
    return ''
  elseif id == 'bubble_quoted_message_frame' then
    return tr('Go to replied message')
  elseif id == 'reactions_bubble_layout' then
    return tr('View reactions')
  elseif id == 'link_preview_frame' then
    return tr('Open link')
  elseif id == 'poll_option_main_layout' then
    return tr('Vote') .. ': ' .. READ.labelOf(button)
  elseif id == 'image' then
    return downloading and '' or tr('Open photo')
  elseif id == 'content' then
    return downloading and '' or tr('Open document')
  elseif id == 'polls_main_layout' then
    local label = READ.labelOf(button)
    return label:lower() == 'enlarge photo' and label or ''
  elseif id == 'control_btn' then
    return (button.className or ''):sub(-11) == 'ImageButton' and READ.labelOf(button) or tr('Download')
  end

  local label = READ.labelOf(button, C.LABEL_DEPTH)
  if label == '' then label = CTRL.clickLabel(button) end
  if label == '' then return '' end
  if label:find('^https?://') then return tr('Open link') end
  return label
end

function CTRL.pressRowButton(button)
  if not button then return end
  local okClick, resClick = pcall(function() return button:click() end)
  if okClick and resClick ~= false then return end
  local okTap, resTap = pcall(function() return button:tap() end)
  if okTap and resTap ~= false then return end
  local cx, cy = U.getBoundsCenter(button)
  if cx and cy and sf.touch and type(sf.touch.tap) == 'function' then
    pcall(function() sf.touch.tap(cx, cy) end)
  end
end

function CTRL.chatActions(row)
  local photo, frame
  for _, item in ipairs(row:findAll({}, C.MAX_CHAT_ITEMS)) do
    local id = U.shortId(item)
    if id == 'contact_photo' or id == 'parent_stack_photo' then
      photo = photo or item
    elseif id == 'contact_selector' then
      frame = frame or item
    end
  end
  local target = photo and photo.clickable and photo or frame
  if not target then return end
  local title = U.present(CTRL.clickLabel(target))
    or (photo and (U.present(CTRL.clickLabel(photo)) or U.present(U.clean(photo.contentDescription))))
    or tr('View profile')
  return {
    { title = title, run = function() CTRL.pressRowButton(target) end },
  }
end

function CTRL.isPrimaryButton(button)
  local id = U.shortId(button)
  return id == 'control_btn' or id == 'image' or id == 'content'
end

-- ============================================================================
-- Event Hooks, Reading Controls & Commands
-- ============================================================================

if type(sf.onSettingChange) == 'function' then
  sf.onSettingChange(function(key, value)
    if key == 'hideMessageElements' then
      S.hideMessageElements = value ~= false
      U.applyMessageElementRules()
    elseif key == 'expandLong' then
      S.expandLong = value ~= false
    elseif key == 'autoExpandIncoming' then
      RM.autoIncoming = value ~= false
    elseif key == 'autoPlayOnSkip' then
      S.autoPlayOnSkip = value ~= false
    elseif key == 'showAudioControl' then
      S.showAudioControl = value ~= false
    elseif key == 'showMessageControl' then
      S.showMessageControl = value ~= false
    elseif key == 'showChatControl' then
      S.showChatControl = value ~= false
    elseif key == 'mirrorInActions' then
      S.mirrorInActions = value == true
    end
  end)
end

if type(sf.onWindowChange) == 'function' then
  sf.onWindowChange(function()
    S.chats = {}
    S.focusedIsAudioRow = false
    RM.bgTried = {}
    RM.cancelExpansion()
    if S.expandLong and RM.autoIncoming and type(sf.setTimeout) == 'function' then
      sf.setTimeout(function()
        RM.lastBgCheck = sf.clock()
        pcall(RM.autoExpandIncoming)
      end, 450)
    end
  end)
end

if type(sf.onContentChange) == 'function' then
  pcall(function()
    sf.onContentChange(function()
      if not S.expandLong or not RM.autoIncoming then return end
      if RM.isExpandingActive() or sf.clock() < S.suppressUntil then return end
      local now = sf.clock()
      if (now - RM.lastBgCheck) < RM.bgThrottleMs then return end
      RM.lastBgCheck = now
      pcall(RM.autoExpandIncoming)
    end)
  end)
end

if type(sf.onAppLeave) == 'function' then
  pcall(function()
    sf.onAppLeave(function()
      RM.bgTried = {}
      RM.cancelExpansion()
    end)
  end)
end

sf.onFocus(function(item, text)
  S.focusCount = S.focusCount + 1
  local id = U.shortId(item)
  S.focusedIsAudioRow = (id == 'conversation_row_voice_note' or id == 'conversation_row_audio')

  if sf.clock() < S.suppressUntil then
    return false
  end
  if not item then return end

  if id == C.ID.voiceButton or (type(text) == 'string' and string.find(text, 'Double tap and hold to record', 1, true)) then
    S.voiceBtnWasLastFocused = true
    local current = S.focusCount
    sf.setTimeout(function()
      if S.focusCount == current and sf.clock() >= S.suppressUntil then
        sf.speak('Voice message', { interrupt = true })
      end
    end, 0)
    return false
  end

  if id == C.ID.pauseResumeButton then
    local lbl = string.lower(U.itemLabel(item))
    if S.voiceBtnWasLastFocused and lbl ~= 'resume' then
      S.voiceBtnWasLastFocused = false
      U.muteForRecording(C.RECORD_MUTE_MS)
      return false
    end
    S.voiceBtnWasLastFocused = false
    return
  end

  S.voiceBtnWasLastFocused = false

  if id:sub(1, 17) == 'conversation_row_' or (id == '' and READ.listOf(item) ~= nil) then
    sf.setTimeout(READ.handleRowFocus, 0, item, text, S.focusCount)
    return false
  end
end)

if type(sf.onSpeech) == 'function' then
  pcall(function()
    sf.onSpeech(function(text)
      if sf.clock() < S.suppressUntil then return false end
      if U.isLiveAudioProgressSpeech(text) then return false end
      if S.voiceBtnWasLastFocused and U.isPauseSpeechText(text) then
        S.voiceBtnWasLastFocused = false
        U.muteForRecording(C.RECORD_MUTE_MS)
        return false
      end
    end)
  end)
end

if type(sf.onAnnouncement) == 'function' then
  pcall(function()
    sf.onAnnouncement(function(text)
      if sf.clock() < S.suppressUntil then return false end
      if U.isLiveAudioProgressSpeech(text) then return false end
    end)
  end)
end

if type(sf.onClick) == 'function' then
  pcall(function()
    sf.onClick(function(item)
      if not item then return end
      local id = U.shortId(item)
      if id == C.ID.voiceButton then
        U.muteForRecording(C.RECORD_MUTE_MS)
        return
      end
      if id == 'conversation_row_image' or id == 'conversation_row_document' then
        local dlBtn = item:find({ id = 'control_btn' })
        if dlBtn and dlBtn.visible and dlBtn.clickable then
          dlBtn:click()
          return false
        end
      end
    end)
  end)
end

if type(sf.onReadingControl) == 'function' then
  sf.onReadingControl('wa_audio', function(item)
    if not S.showAudioControl or not item or not item.visible then return nil end
    return CTRL.buildAudio(item)
  end)

  sf.onReadingControl('wa_message', function(item)
    if not S.showMessageControl or not item or not item.visible then return nil end
    return CTRL.buildMessage(item)
  end)

  sf.onReadingControl('wa_chat', function(item)
    if not S.showChatControl or not item or not item.visible then return nil end
    return CTRL.buildChat(item)
  end)
end

sf.onActions(function(item)
  if not item or not item.visible then return nil end

  if U.shortId(item) == C.ID.chatRow then
    return CTRL.chatActions(item)
  end

  local row = U.fastMessageRow(item)
  if not row then return nil end

  local primary, secondary, seenTitles = {}, {}, {}
  local buttons = U.safeFindAll(row, { clickable = true }, C.MAX_BUTTONS) or {}
  local downloading = false
  for _, button in ipairs(buttons) do
    if U.shortId(button) == 'control_btn' and (button.className or ''):sub(-11) ~= 'ImageButton' then
      downloading = true
      break
    end
  end

  for _, button in ipairs(buttons) do
    if button ~= row and button.visible ~= false then
      local title = CTRL.titleOf(button, downloading)
      if title ~= '' and not seenTitles[title] then
        seenTitles[title] = true
        local targetBtn = button
        local entry = {
          title = title,
          first = true,
          run = function() CTRL.pressRowButton(targetBtn) end,
        }
        if CTRL.isPrimaryButton(button) then
          primary[#primary + 1] = entry
        else
          secondary[#secondary + 1] = entry
        end
      end
    end
  end

  for _, entry in ipairs(secondary) do
    primary[#primary + 1] = entry
  end

  if S.mirrorInActions then
    local extraGroups = {
      CTRL.buildAudio(row),
      CTRL.buildMessage(row),
      CTRL.buildChat(row),
    }
    for _, grp in ipairs(extraGroups) do
      if type(grp) == 'table' then
        for _, entry in ipairs(grp) do
          if not seenTitles[entry.title] then
            seenTitles[entry.title] = true
            primary[#primary + 1] = entry
          end
        end
      end
    end
  end

  return #primary > 0 and primary or nil
end)

sf.onCommand('waCustomizeActions', function() CFG.openCustomizer() end)
sf.onCommand('waToggleHideMessageElements', U.toggleHideMessageElements)
sf.onCommand('waToggleAutoPlayOnSkip', U.toggleAutoPlayOnSkip)
sf.onCommand('waNextAudioPlay', function() AUDIO.skip(1, true, sf.screen.focused()) end)
sf.onCommand('waPrevAudioPlay', function() AUDIO.skip(-1, true, sf.screen.focused()) end)
sf.onCommand('waClearChat', function() CHAT.clearCurrent(false) end)
sf.onCommand('waClearChatDirect', function() CHAT.clearCurrent(true) end)
sf.onCommand('waRecordLock', REC.start)
sf.onCommand('waPause', REC.pause)
sf.onCommand('waResume', REC.resume)
sf.onCommand('waTogglePauseResume', REC.togglePauseResume)
sf.onCommand('waPreview', REC.preview)
sf.onCommand('waSend', REC.send)
sf.onCommand('waDiscard', REC.discard)
sf.onCommand('waViewContact', function() MSG.viewContact(sf.screen.focused()) end)
sf.onCommand('waStartSelection', function() MSG.startSelection(sf.screen.focused()) end)
sf.onCommand('waShare', function() MSG.share(sf.screen.focused()) end)
sf.onCommand('waShareGemini', function() MSG.shareToGemini(sf.screen.focused()) end)
sf.onCommand('waReply', function() MSG.reply(sf.screen.focused()) end)
sf.onCommand('waForward', function() MSG.forward(sf.screen.focused()) end)
sf.onCommand('waMessageInfo', function() MSG.info(sf.screen.focused()) end)
sf.onCommand('waSeekForward', function() AUDIO.seekRelative(10, sf.screen.focused()) end)
sf.onCommand('waSeekBackward', function() AUDIO.seekRelative(-10, sf.screen.focused()) end)
sf.onCommand('waSeekPosition', function() AUDIO.openSeekDialog(sf.screen.focused()) end)
sf.onCommand('waAudioSpeed', function() AUDIO.toggleSpeed(sf.screen.focused()) end)
