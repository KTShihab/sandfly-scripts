local manifest = {
  id = 'kts-blindgram-control-suite',
  name = 'blindGram Control Suite',
  version = '2.10',
  author = 'Shihabudheen K.T',
  minApiVersion = 1,
  testedApiVersion = 7,
  description = 'A control suite for the blindGram messenger. The usual actions are commands, so they can sit on a gesture or in the Actions menu instead of being hunted for on the screen: the menus of the main screen, a chat and a message, the bottom tabs, mute, pin, delete, search, archive, read or unread, chat folders and a new message, the audio player, the message box, media, voice messages, and reply, Voice Transcription, forward and share for a message.\n\nFeatures:\n- Menus for the main screen, a chat and a message\n- Mute, pin, delete, search, archive, mark read or unread, switch folder, new message\n- Audio player: play or pause, rewind, forward, speed, close\n- Chat: focus the message box, attach media, record or send a voice message\n- Message: reply, Open Voice Transcription, forward, share\n- One control menu that gathers the actions in a single place',
  apps = { 'me.blindgram.messenger' },
  permissions = { 'screen', 'speech', 'actions', 'dialogs', 'input' },
  commands = {
    { id = 'bgMenu', title = 'blindGram: Open control menu' },
    { id = 'bgMsgMenu', title = 'blindGram: Open message options menu' },
    { id = 'bgChatMoreMenu', title = 'blindGram: Open chat More options menu' },
    { id = 'bgTabsMenu', title = 'blindGram: Switch bottom tab' },
    { id = 'bgToggleMute', title = 'blindGram: Mute or unmute' },
    { id = 'bgTogglePin', title = 'blindGram: Pin or unpin' },
    { id = 'bgDelete', title = 'blindGram: Delete chat or message' },
    { id = 'bgSearch', title = 'blindGram: Search chats or in chat' },
    { id = 'bgArchive', title = 'blindGram: Archive or unarchive chat' },
    { id = 'bgToggleRead', title = 'blindGram: Mark chat as read or unread' },
    { id = 'bgSwitchFolder', title = 'blindGram: Switch chat folder' },
    { id = 'bgNewMessage', title = 'blindGram: New message' },
    { id = 'bgAudioPlayPause', title = 'blindGram Audio: Play or pause' },
    { id = 'bgAudioRewind', title = 'blindGram Audio: Rewind' },
    { id = 'bgAudioForward', title = 'blindGram Audio: Forward' },
    { id = 'bgAudioSpeed', title = 'blindGram Audio: Change playback speed' },
    { id = 'bgAudioClose', title = 'blindGram Audio: Close audio player' },
    { id = 'bgFocusMessageBox', title = 'blindGram Chat: Focus message box' },
    { id = 'bgAttachMedia', title = 'blindGram Chat: Attach media' },
    { id = 'bgRecordVoice', title = 'blindGram Chat: Record or send voice message' },
    { id = 'bgMsgReply', title = 'blindGram Message: Reply' },
    { id = 'bgMsgTranscribe', title = 'blindGram Message: Open Voice Transcription' },
    { id = 'bgMsgForward', title = 'blindGram Message: Forward' },
    { id = 'bgMsgShare', title = 'blindGram Message: Share' },
  },
}

local MAX_SCAN = 260
local MENU_DELAY = 320
local MAIN_ANCHORS = { 'Unpin', 'Pin', 'Add to folder', 'Mark as read', 'Mark as unread', 'Delete from cache' }
local CHAT_ANCHORS = { 'Go to First Message', 'Go to Top', 'Clear History', 'Boost Group', 'Announce user status in chat', 'Checked Emoji', 'Checked Sender' }
local MSG_ANCHORS = { 'Forward Without Quote', 'Multi Forward', 'Save to Saved Messages', 'Forward Here', 'Open Voice Transcription', 'Mark Message', 'Save to Music', 'Save to Downloads', 'Save to Gallery', 'Copy Link', 'Report' }

local NON_MSG_LABELS = {
  ['go back'] = true, ['more options'] = true, ['profile photo'] = true,
  ['attach media'] = true, ['record voice message'] = true, ['record video message'] = true,
  ['send'] = true, ['send voice message'] = true, ['message'] = true,
  ['emoji, stickers, and gifs'] = true, ['bot commands'] = true,
  ['pause'] = true, ['play'] = true, ['rewind'] = true, ['forward'] = true,
  ['close audio player'] = true, ['pinned message'] = true, ['pinned message list'] = true,
  ['new message'] = true, ['post story'] = true, ['search chats'] = true,
}

local st = { enterAt = 0, noEnterUntil = 0, muteUntil = 0, timer = nil, selMethod = nil, msgMethod = nil, recording = false }

local function trim(s) return (string.match(s or '', '^%s*(.-)%s*$')) end
local function labelOf(n)
  if not n then return '' end
  local d = trim(n.contentDescription)
  return d ~= '' and d or trim(n.text)
end

local function unmute()
  st.muteUntil = 0
  if st.timer and type(sf.clearTimer) == 'function' then pcall(sf.clearTimer, st.timer) st.timer = nil end
  if sf.feedback and type(sf.feedback.unmute) == 'function' then pcall(sf.feedback.unmute) end
end

local function muteTemp(ms)
  st.muteUntil = sf.clock() + ms
  if st.timer and type(sf.clearTimer) == 'function' then pcall(sf.clearTimer, st.timer) st.timer = nil end
  if sf.feedback and type(sf.feedback.mute) == 'function' then
    if not pcall(sf.feedback.mute) then pcall(sf.feedback.mute, ms) end
  end
  if sf.speech and type(sf.speech.stop) == 'function' then pcall(sf.speech.stop) end
  if type(sf.setTimeout) == 'function' then
    st.timer = sf.setTimeout(function()
      st.timer = nil
      if sf.clock() >= st.muteUntil then unmute() end
    end, ms + 50)
  end
end

local function say(t)
  if t and t ~= '' then unmute() sf.speak(t, { interrupt = true }) end
end

local function boundsOf(n)
  local b = n and n.bounds
  if type(b) ~= 'table' then return nil end
  if type(b.left) == 'number' and b.right > b.left and b.bottom > b.top then
    return { left = b.left, top = b.top, right = b.right, bottom = b.bottom }
  elseif type(b.x) == 'number' and b.width > 0 and b.height > 0 then
    return { left = b.x, top = b.y, right = b.x + b.width, bottom = b.y + b.height }
  end
  return nil
end

local function centerOf(n)
  local b = boundsOf(n)
  if not b then return nil, nil end
  return math.floor((b.left + b.right) / 2), math.floor((b.top + b.bottom) / 2)
end

local function activeNodes(limit)
  local ok, items = pcall(function() return sf.screen.findAll({}, limit or MAX_SCAN) end)
  if ok and type(items) == 'table' and #items > 0 then return items end
  local okR, root = pcall(function() return sf.screen.root() end)
  if okR and root then
    local okA, all = pcall(function() return root:findAll({}, limit or MAX_SCAN) end)
    if okA and type(all) == 'table' then return all end
  end
  return {}
end

local function allWindows()
  if not sf.screen or type(sf.screen.windows) ~= 'function' then return {} end
  local ok, w = pcall(sf.screen.windows)
  return (ok and type(w) == 'table') and w or {}
end

local function winRoot(w)
  if not w then return nil end
  if type(w.findAll) == 'function' then return w end
  local ok, r = pcall(function() return w.root end)
  if ok and r then
    if type(r) == 'function' then
      local ok2, rn = pcall(function() return w:root() end)
      return ok2 and rn or nil
    end
    return r
  end
  return nil
end

local function waitFor(fn, ms)
  local stop = sf.clock() + (ms or 750)
  repeat
    local r = fn()
    if r then return r end
    sf.sleep(50)
  until sf.clock() >= stop
  return nil
end

local function clickableOf(n)
  local cur = n
  for _ = 1, 6 do
    if not cur then break end
    if cur.clickable then return cur end
    local ok, p = pcall(function() return cur:parent() end)
    if not ok then break end
    cur = p
  end
  return n
end

local function activate(n, verifyFn, ms)
  if not n then return false end
  local t = clickableOf(n)
  if t.clickable then
    local okC, resC = pcall(function() return t:click() end)
    if not verifyFn then return okC and resC ~= false end
    if waitFor(verifyFn, ms or 550) then return true end
  end
  if t.visible ~= false then
    pcall(function() t:tap() end)
    if not verifyFn or waitFor(verifyFn, ms or 650) then return true end
    local cx, cy = centerOf(t)
    if cx and cy and sf.touch and type(sf.touch.tap) == 'function' then
      pcall(sf.touch.tap, cx, cy)
      if not verifyFn or waitFor(verifyFn, ms or 650) then return true end
    end
  end
  return false
end

local function matchList(items, labels, exact, offscreen)
  if type(items) ~= 'table' then return nil, nil end
  for _, w in ipairs(labels) do
    local wl = string.lower(w)
    for _, n in ipairs(items) do
      if n and (offscreen or n.visible ~= false) then
        local d, t = string.lower(trim(n.contentDescription)), string.lower(trim(n.text))
        if d == wl or t == wl or (not exact and ((d ~= '' and string.find(d, wl, 1, true)) or (t ~= '' and string.find(t, wl, 1, true)))) then
          return n, (trim(n.text) ~= '' and trim(n.text) or trim(n.contentDescription))
        end
      end
    end
  end
  return nil, nil
end

local function findIn(container, labels, exact, offscreen)
  if not container then return nil, nil end
  local ok, items = pcall(function() return container:findAll({}, 80) end)
  return (ok and type(items) == 'table') and matchList(items, labels, exact, offscreen) or nil, nil
end

local function findAcross(labels, exact, offscreen)
  for _, w in ipairs(allWindows()) do
    local r = winRoot(w)
    if r then
      local ok, items = pcall(function() return r:findAll({}, 120) end)
      if ok then
        local hit, lbl = matchList(items, labels, exact, offscreen)
        if hit then return hit, lbl end
      end
    end
  end
  local hit, lbl = matchList(activeNodes(), labels, exact, offscreen)
  if hit then return hit, lbl end
  return nil, nil
end

local function findBtn(labels, opts)
  opts = opts or {}
  local items = opts.items or activeNodes()
  for _, w in ipairs(labels) do
    local wl = string.lower(w)
    for _, n in ipairs(items) do
      if n and n.visible ~= false then
        local d, t = string.lower(trim(n.contentDescription)), string.lower(trim(n.text))
        local ok = false
        if opts.prefix then
          ok = string.sub(d, 1, #wl) == wl or (not opts.descOnly and string.sub(t, 1, #wl) == wl)
        elseif opts.descOnly then
          ok = (d == wl)
        elseif opts.textOnly then
          ok = (t == wl)
        else
          ok = (d == wl or t == wl)
        end
        if ok then
          if opts.role and string.lower(tostring(n.role or '')) ~= opts.role then ok = false end
          if ok and opts.bottom then
            local b = boundsOf(n)
            if not b or b.top <= 1200 then ok = false end
          end
          if ok then return n end
        end
      end
    end
  end
  return nil
end

local function isList(n)
  if not n then return false end
  local r = string.lower(tostring(n.role or ''))
  local c = string.lower(tostring(n.className or ''))
  return r == 'list' or string.find(c, 'recyclerview', 1, true) ~= nil or string.find(c, 'listview', 1, true) ~= nil
end

local function scrollBox(box, dir)
  if not box then return false end
  if dir == 'down' and type(box.scrollForward) == 'function' and pcall(function() box:scrollForward() end) then
    sf.sleep(240) return true
  elseif dir == 'up' and type(box.scrollBackward) == 'function' and pcall(function() box:scrollBackward() end) then
    sf.sleep(240) return true
  end
  local b = boundsOf(box)
  if b and sf.touch and type(sf.touch.swipe) == 'function' then
    local cx, h = math.floor((b.left + b.right) / 2), b.bottom - b.top
    local y1 = dir == 'down' and math.floor(b.bottom - h * 0.22) or math.floor(b.top + h * 0.22)
    local y2 = dir == 'down' and math.floor(b.top + h * 0.22) or math.floor(b.bottom - h * 0.22)
    if pcall(sf.touch.swipe, cx, y1, cx, y2, 260) or pcall(sf.touch.swipe, cx, y1, cx, y2) then
      sf.sleep(260) return true
    end
  end
  return false
end

local function popupScrollView(anchors)
  local function inspect(r)
    if not r then return nil end
    local ok, items = pcall(function() return r:findAll({}, 120) end)
    if not ok or not matchList(items, anchors, true, true) then return nil end
    for _, n in ipairs(items) do
      if string.lower(tostring(n.role or '')) == 'scroll_view' then return n end
    end
    return r
  end
  for _, w in ipairs(allWindows()) do
    local sv = inspect(winRoot(w))
    if sv then return sv end
  end
  local okR, root = pcall(function() return sf.screen.root() end)
  return (okR and root) and inspect(root) or nil
end

local function clickPopupItem(anchors, labels, opts)
  opts = opts or {}
  local exact = opts.exact ~= false
  local function alive() return findAcross(anchors, true, true) ~= nil end
  local function locate(off)
    local sv = popupScrollView(anchors)
    if not sv then return nil, nil, nil end
    local ok, items = pcall(function() return sv:findAll({}, 120) end)
    if not ok then return nil, nil, sv end
    if opts.pattern then
      for _, n in ipairs(items) do
        if n and (off or n.visible ~= false) then
          local t = trim(n.text)
          if t ~= '' and string.match(t, opts.pattern) and (not opts.exclude or not string.match(string.lower(t), opts.exclude)) then
            return n, t, sv
          end
        end
      end
      return nil, nil, sv
    end
    local h, m = matchList(items, labels, exact, off)
    if not h and exact then h, m = matchList(items, labels, false, off) end
    return h, m, sv
  end

  local n, m, sv = locate(false)
  if n then return activate(n, function() return not alive() end, 750), m end

  local offN, offM
  offN, offM, sv = locate(true)
  if offN then
    local t = clickableOf(offN)
    if t.clickable then
      pcall(function() t:click() end)
      if waitFor(function() return not alive() end, 550) then return true, offM end
    end
    local sb, ib = boundsOf(sv), boundsOf(t)
    local dirs = (sb and ib and ib.top < sb.top) and { 'up', 'up', 'down', 'down' } or { 'down', 'down', 'up', 'up' }
    for _, d in ipairs(dirs) do
      if not scrollBox(sv, d) then break end
      n, m, sv = locate(false)
      if n then return activate(n, function() return not alive() end, 750), m end
    end
  else
    for _, d in ipairs({ 'down', 'down', 'up', 'up' }) do
      if not sv or not scrollBox(sv, d) then break end
      n, m, sv = locate(false)
      if n then return activate(n, function() return not alive() end, 750), m end
    end
  end
  return false, nil
end

local function choose(title, entries)
  if not sf.ui or type(sf.ui.choose) ~= 'function' then sf.playSound('beep') say('Menu dialog unavailable') return nil end
  local labels = {}
  for i, e in ipairs(entries) do labels[i] = e.title end
  st.noEnterUntil = sf.clock() + 15000
  local ok, ch = pcall(sf.ui.choose, title, labels)
  if not ok then ok, ch = pcall(sf.ui.choose, { title = title, items = labels }) end
  if not ok then ok, ch = pcall(sf.ui.choose, labels, title) end
  if not ok then sf.playSound('beep') say('Could not open menu. ' .. tostring(ch)) return nil end
  if ch == nil or ch == false then return nil end
  if type(ch) == 'number' then return ch == 0 and entries[1] or entries[ch] end
  if type(ch) == 'string' then for _, e in ipairs(entries) do if e.title == ch then return e end end end
  if type(ch) == 'table' then
    local idx, val = ch.index or ch.position, ch.value or ch.title or ch.label
    if type(idx) == 'number' then return idx == 0 and entries[1] or entries[idx] end
    if type(val) == 'string' then for _, e in ipairs(entries) do if e.title == val then return e end end end
  end
  return nil
end

local function isInsideChat(items)
  local hasGoBack, hasNewMsg = false, false
  for _, n in ipairs(items or activeNodes(120)) do
    if n and n.visible ~= false then
      local d, h, r = string.lower(trim(n.contentDescription)), string.lower(trim(n.hint)), string.lower(tostring(n.role or ''))
      if d == 'attach media' or d == 'record voice message' or d == 'record video message' or d == 'close audio player'
          or d == 'send' or d == 'pause recording' or d == 'resume recording'
          or (r == 'edit_text' and h == 'message') or (r == 'list' and n.longClickable) then
        return true
      end
      if d == 'go back' then hasGoBack = true end
      if d == 'new message' then hasNewMsg = true end
    end
  end
  return hasGoBack and not hasNewMsg
end

local function detectMediaType(desc)
  local s = string.lower(desc or '')
  if s == '' then return nil end
  if string.find(s, '%.mp3') or string.find(s, '%.m4a') or string.find(s, '%.wav')
      or string.find(s, '%.ogg') or string.find(s, '%.opus') or string.find(s, '%.flac')
      or string.find(s, '%.aac') or string.find(s, 'audio', 1, true)
      or string.find(s, 'music', 1, true) or string.find(s, 'voice message', 1, true) then
    return 'audio'
  end
  if string.find(s, '%.jpg') or string.find(s, '%.jpeg') or string.find(s, '%.png')
      or string.find(s, '%.webp') or string.find(s, '%.gif') or string.find(s, '%.mp4')
      or string.find(s, '%.mkv') or string.find(s, '%.mov')
      or string.find(s, 'photo', 1, true) or string.find(s, 'picture', 1, true)
      or string.find(s, 'image', 1, true) or string.find(s, 'video', 1, true) then
    return 'gallery'
  end
  if string.find(s, '%.pdf') or string.find(s, '%.apk') or string.find(s, '%.doc')
      or string.find(s, '%.xls') or string.find(s, '%.ppt') or string.find(s, '%.txt')
      or string.find(s, '%.zip') or string.find(s, '%.rar') or string.find(s, '%.7z')
      or string.find(s, '%.lua') or string.find(s, '%.epub') or string.find(s, '%.csv')
      or string.find(s, '%.html') or string.find(s, '%.json') or string.find(s, '%.xml')
      or string.find(s, 'document', 1, true) or string.find(s, 'file', 1, true) then
    return 'document'
  end
  return nil
end

-- ============================================================================
-- Main Screen: Chat Selection & Navigation
-- ============================================================================

local function isChatRow(n)
  if not n or n.visible == false or n.longClickable or string.lower(tostring(n.role or '')) ~= 'view_group' then return false end
  if trim(n.contentDescription) == '' then return false end
  local ok, p = pcall(function() return n:parent() end)
  return ok and isList(p) and not p.longClickable
end

local function isMsgRowFast(n)
  if not n or n.heading then return false end
  local r = string.lower(tostring(n.role or ''))
  if r == 'edit_text' or r == 'image_button' or r == 'list' then return false end
  local lbl = string.lower(labelOf(n))
  if lbl == '' or NON_MSG_LABELS[lbl] then return false end
  return n.longClickable == true
end

local function findRow(item, checkFn)
  local n = item or sf.screen.focused()
  for _ = 1, 6 do
    if not n then return nil end
    if checkFn(n) then return n end
    local ok, p = pcall(function() return n:parent() end)
    if not ok then break end
    n = p
  end
  return nil
end

local function captureRow(item, checkFn)
  local r = findRow(item, checkFn)
  if not r then return nil end
  local cx, cy = centerOf(r)
  return { row = r, desc = labelOf(r), bounds = boundsOf(r), cx = cx, cy = cy }
end

local function resolveRow(ctx, checkFn)
  if not ctx or not ctx.desc or ctx.desc == '' then return ctx end
  local pref = string.sub(ctx.desc, 1, 50)
  for _, n in ipairs(activeNodes()) do
    if checkFn(n) then
      local d = labelOf(n)
      if d == ctx.desc or string.sub(d, 1, #pref) == pref then
        local cx, cy = centerOf(n)
        return { row = n, desc = d, bounds = boundsOf(n), cx = cx or ctx.cx, cy = cy or ctx.cy }
      end
    end
  end
  return ctx
end

local function findSelBar()
  for _, n in ipairs(activeNodes(100)) do
    if n and n.visible ~= false and string.match(labelOf(n), '^%d+%s+[Ss]elected$') then
      local ok, p = pcall(function() return n:parent() end)
      if ok and p then return p end
    end
  end
  return nil
end

local function ensureChatSel(saved)
  local bar = findSelBar()
  if bar then return bar end
  local ctx = saved and resolveRow(saved, isChatRow) or captureRow(nil, isChatRow)
  if not ctx then sf.playSound('beep') say('Focus a chat first') return nil end
  if string.find(string.lower(ctx.desc), '^archived chats') then sf.playSound('beep') say('Cannot select Archived Chats') return nil end
  local methods = st.selMethod and { st.selMethod, 'longPress', 'coordLongPress', 'longClick' } or { 'longPress', 'coordLongPress', 'longClick' }
  for _, m in ipairs(methods) do
    local ok = false
    if m == 'longPress' and ctx.row then ok = pcall(function() ctx.row:longPress() end)
    elseif m == 'coordLongPress' and ctx.cx and sf.touch and type(sf.touch.longPress) == 'function' then ok = pcall(sf.touch.longPress, ctx.cx, ctx.cy)
    elseif m == 'longClick' and ctx.row then ok = pcall(function() ctx.row:longClick() end) end
    if ok and waitFor(findSelBar, 700) then
      st.selMethod = m
      sf.sleep(80)
      return findSelBar()
    end
  end
  sf.playSound('beep') say('Could not select chat') return nil
end

local function mainBarAct(labels, name, saved, expectClose)
  local bar = ensureChatSel(saved)
  if not bar then return end
  local btn, lbl = findIn(bar, labels, true, false)
  if not btn then sf.playSound('beep') say(name .. ' not available') return end
  local vfn = expectClose and (function() return findSelBar() == nil end) or nil
  activate(btn, vfn, 700)
  say(lbl or name)
end

local function mainPopupAct(labels, name, saved)
  local bar = ensureChatSel(saved)
  if not bar then return end
  local more = findIn(bar, { 'More options' }, true, false)
  if not more or not activate(more, function() return findAcross(MAIN_ANCHORS, true, true) ~= nil end, 750) then
    sf.playSound('beep') say('More options did not open') return
  end
  sf.sleep(100)
  local ok, lbl = clickPopupItem(MAIN_ANCHORS, labels, { exact = true })
  if ok then say(lbl or name) else sf.playSound('beep') say(name .. ' not available') end
end

local function mainTap(labels, name, opts)
  local btn = findBtn(labels, opts)
  if not btn then sf.playSound('beep') say(name .. ' not found') return end
  activate(btn, nil, 400)
  say(name)
end

local function openTab(label, desc)
  local btn = (desc and findBtn({ desc }, { descOnly = true })) or findBtn({ label }, { textOnly = true, bottom = true }) or findBtn({ label }, { textOnly = true })
  if not btn then sf.playSound('beep') say(label .. ' tab not found') return end
  activate(btn, nil, 400)
  say(label)
end

local function openTabsMenu()
  local p = choose('blindGram Tabs', {
    { title = 'Chats', run = function() openTab('Chats') end },
    { title = 'Contacts', run = function() openTab('Contacts') end },
    { title = 'Settings', run = function() openTab('Settings') end },
    { title = 'blindGram Area', run = function() openTab('blindGram Area', 'blindGram Area') end },
    { title = 'Profile', run = function() openTab('Profile') end },
  })
  if p then pcall(sf.sleep, MENU_DELAY) p.run() end
end

local function switchFolder()
  local folders, seen = {}, {}
  for _, n in ipairs(activeNodes()) do
    if n and n.visible ~= false then
      local r = string.lower(tostring(n.role or ''))
      if r ~= 'view_group' and r ~= 'list' and r ~= 'edit_text' and r ~= 'image_button' then
        local ok, p = pcall(function() return n:parent() end)
        if ok and isList(p) then
          local l = labelOf(n)
          if l ~= '' and not seen[l] then
            seen[l] = true
            folders[#folders + 1] = { title = n.selected and (l .. ' (selected)') or l, raw = l }
          end
        end
      end
    end
  end
  if #folders == 0 then sf.playSound('beep') say('No chat folders found') return end
  local p = choose('blindGram Folders', folders)
  if not p then return end
  pcall(sf.sleep, MENU_DELAY)
  local btn = findBtn({ p.raw }, { descOnly = true }) or findBtn({ p.raw })
  if btn then activate(btn, nil, 400) say(p.raw) else sf.playSound('beep') say('Could not switch folder') end
end

-- ============================================================================
-- In-Chat: Audio Player, Composer, More Options & Message Options
-- ============================================================================

local function audioOpen(items)
  return findBtn({ 'Close audio player' }, { descOnly = true, role = 'image_button', items = items }) ~= nil
    or findBtn({ 'Playback Speed' }, { descOnly = true, prefix = true, role = 'image_button', items = items }) ~= nil
end

local function audioPlayPause()
  local btn = findBtn({ 'Pause', 'Play' }, { descOnly = true, role = 'image_button' })
  if not btn then sf.playSound('beep') say('Audio player is not open') return end
  local isPause = string.lower(trim(btn.contentDescription)) == 'pause'
  if not isPause and sf.speech and type(sf.speech.stop) == 'function' then pcall(sf.speech.stop) end
  activate(btn, nil, 300)
  if isPause then say('Paused') end
end

local function audioSpeed()
  local btn = findBtn({ 'Playback Speed' }, { descOnly = true, prefix = true, role = 'image_button' })
  if not btn then sf.playSound('beep') say('Playback speed button not found') return end
  activate(btn, nil, 300)
  sf.sleep(200)
  local upd = findBtn({ 'Playback Speed' }, { descOnly = true, prefix = true, role = 'image_button' })
  say(upd and trim(upd.contentDescription) or 'Playback speed changed')
end

local function audioStatus()
  local items = activeNodes(80)
  if not audioOpen(items) then sf.playSound('beep') say('Audio player is not open') return end
  local parts = {}
  local pb = findBtn({ 'Pause', 'Play' }, { descOnly = true, role = 'image_button', items = items })
  if pb then parts[#parts + 1] = string.lower(trim(pb.contentDescription)) == 'pause' and 'Playing' or 'Paused' end
  for _, n in ipairs(items) do
    local l = labelOf(n)
    if n.visible ~= false and string.match(l, '^%d+:%d+') then parts[#parts + 1] = l break end
  end
  local sp = findBtn({ 'Playback Speed' }, { descOnly = true, prefix = true, role = 'image_button', items = items })
  if sp then parts[#parts + 1] = trim(sp.contentDescription) end
  say(#parts > 0 and table.concat(parts, ', ') or 'Audio player is open')
end

local function chatHeaderNode()
  local back = findBtn({ 'Go back' }, { descOnly = true })
  if not back then return nil, nil end
  local okP, bar = pcall(function() return back:parent() end)
  if not okP or not bar then return nil, nil end
  local okK, kids = pcall(function() return bar:findAll({}, 15) end)
  if okK and type(kids) == 'table' then
    for _, n in ipairs(kids) do
      local d = trim(n.contentDescription)
      local dl = string.lower(d)
      if n.visible ~= false and n.clickable and d ~= '' and dl ~= 'go back' and dl ~= 'more options' and dl ~= 'profile photo' then
        return n, d
      end
    end
  end
  return nil, nil
end

local function recordOrSendVoice()
  local items = activeNodes(100)
  local sendBtn = findBtn({ 'Send', 'Send voice message' }, { descOnly = true, items = items })
  local recBtn = findBtn({ 'Record voice message' }, { descOnly = true, items = items })

  if sendBtn and not recBtn then
    unmute()
    st.recording = false
    activate(sendBtn, nil, 400)
    say('Sent')
    return
  end

  if not recBtn then
    local vid = findBtn({ 'Record video message' }, { descOnly = true, items = items })
    if vid then
      activate(vid, nil, 300)
      sf.sleep(250)
      recBtn = findBtn({ 'Record voice message' }, { descOnly = true })
    end
  end

  if not recBtn then
    st.recording = false
    sf.playSound('beep')
    say('Record voice button not found')
    return
  end

  local cx, cy = centerOf(recBtn)
  if not cx or not sf.touch or type(sf.touch.swipe) ~= 'function' then
    sf.playSound('beep')
    say('Touch swipe unavailable')
    return
  end

  st.recording = true
  muteTemp(3500)
  local ty = math.max(100, cy - 420)
  if not (pcall(sf.touch.swipe, cx, cy, cx, ty, 850) or pcall(sf.touch.swipe, cx, cy, cx, ty)) then
    st.recording = false
    unmute()
    sf.playSound('beep')
    say('Could not start recording')
  end
end

local function chatMoreAct(labels, name, exact)
  if not findAcross(CHAT_ANCHORS, true, true) then
    local more = findBtn({ 'More options' }, { descOnly = true, role = 'image_button' }) or findBtn({ 'More options' }, { descOnly = true })
    if not more or not activate(more, function() return findAcross(CHAT_ANCHORS, true, true) ~= nil end, 800) then
      sf.playSound('beep') say('Chat More options did not open') return
    end
    sf.sleep(100)
  end
  local ok, lbl = clickPopupItem(CHAT_ANCHORS, labels, { exact = exact ~= false })
  if ok then say(lbl or name) else sf.playSound('beep') say(name .. ' not available') end
end

local function openChatMoreMenu()
  local p = choose('Chat More Options', {
    { title = 'Go to First Message', run = function() chatMoreAct({ 'Go to First Message' }, 'Go to First Message', true) end },
    { title = 'Go to Top', run = function() chatMoreAct({ 'Go to Top' }, 'Go to Top', true) end },
    { title = 'Search in chat', run = function() chatMoreAct({ 'Search' }, 'Search', true) end },
    { title = 'Mute or unmute chat', run = function() chatMoreAct({ 'Unmute', 'Mute' }, 'Mute toggle', true) end },
    { title = 'Toggle Checked Emoji', run = function() chatMoreAct({ 'Checked Emoji', 'Unchecked Emoji', 'Emoji' }, 'Emoji reading', false) end },
    { title = 'Toggle Hide chat and message visuals', run = function() chatMoreAct({ 'Hide chat and message visuals', 'Show chat and message visuals', 'visuals' }, 'Chat visuals', false) end },
    { title = 'Toggle Keep current focus on jump', run = function() chatMoreAct({ 'Keep current focus when jumping to a message', 'Keep current focus' }, 'Keep focus', false) end },
    { title = 'Toggle Announce user status', run = function() chatMoreAct({ 'Announce user status in chat', 'Announce user status' }, 'User status', false) end },
    { title = 'Toggle Checked Sender', run = function() chatMoreAct({ 'Checked Sender', 'Unchecked Sender', 'Sender' }, 'Sender reading', false) end },
    { title = 'Boost Group', run = function() chatMoreAct({ 'Boost Group', 'Boost Channel' }, 'Boost Group', false) end },
    { title = 'Clear History', run = function() chatMoreAct({ 'Clear History' }, 'Clear History', true) end },
  })
  if p then pcall(sf.sleep, MENU_DELAY) p.run() end
end

local function ensureMsgPopup(saved)
  if findAcross(MSG_ANCHORS, true, true) then return true end
  local ctx = saved and resolveRow(saved, isMsgRowFast) or captureRow(nil, isMsgRowFast)
  if not ctx then sf.playSound('beep') say('Focus a message first') return false end
  local order = st.msgMethod and { st.msgMethod, 'customAction', 'tapRight', 'click', 'longPress', 'longClick' } or { 'customAction', 'tapRight', 'click', 'longPress', 'longClick' }
  local popupUp = function() return findAcross(MSG_ANCHORS, true, true) ~= nil end
  for _, m in ipairs(order) do
    local ok = false
    if m == 'customAction' and ctx.row then
      if type(ctx.row.performAction) == 'function' then ok = pcall(function() ctx.row:performAction('Message options') end)
      elseif type(ctx.row.action) == 'function' then ok = pcall(function() ctx.row:action('Message options') end) end
    elseif m == 'tapRight' and sf.touch and type(sf.touch.tap) == 'function' then
      local b = ctx.bounds or boundsOf(ctx.row)
      if b then
        local out = string.find(ctx.desc or '', '^You,') ~= nil
        ok = pcall(sf.touch.tap, math.floor(b.left + (b.right - b.left) * (out and 0.62 or 0.72)), math.floor((b.top + b.bottom) / 2))
      end
    elseif m == 'click' and ctx.row then ok = pcall(function() ctx.row:click() end)
    elseif m == 'longPress' and ctx.row then ok = pcall(function() ctx.row:longPress() end)
    elseif m == 'longClick' and ctx.row then ok = pcall(function() ctx.row:longClick() end) end
    if ok and waitFor(popupUp, 750) then
      st.msgMethod = m
      sf.sleep(150)
      return true
    end
  end
  sf.playSound('beep') say('Could not open message options') return false
end

local function msgAct(labels, name, saved, opts)
  opts = opts or {}
  if not ensureMsgPopup(saved) then return end
  local ok, lbl = clickPopupItem(MSG_ANCHORS, labels, opts)
  if ok then
    if not opts.silent then say(lbl or name) end
  else
    sf.playSound('beep') say(name .. ' not available')
  end
end

local function msgEntries(ctx)
  local list = {
    { title = 'Reply', run = function() msgAct({ 'Reply' }, 'Reply', ctx) end },
    { title = 'Copy Link', run = function() msgAct({ 'Copy Link' }, 'Copy Link', ctx) end },
    { title = 'Forward', run = function() msgAct({ 'Forward' }, 'Forward', ctx) end },
    { title = 'Forward Without Quote', run = function() msgAct({ 'Forward Without Quote' }, 'Forward Without Quote', ctx) end },
    { title = 'Multi Forward', run = function() msgAct({ 'Multi Forward' }, 'Multi Forward', ctx) end },
    { title = 'Save to Saved Messages', run = function() msgAct({ 'Save to Saved Messages' }, 'Save to Saved Messages', ctx) end },
    { title = 'Forward Here', run = function() msgAct({ 'Forward Here' }, 'Forward Here', ctx) end },
    { title = 'Pin or unpin', run = function() msgAct({ 'Pin', 'Unpin' }, 'Pin', ctx) end },
    { title = 'Edit', run = function() msgAct({ 'Edit' }, 'Edit', ctx) end },
    { title = 'Delete', run = function() msgAct({ 'Delete' }, 'Delete', ctx) end },
    { title = 'Mark Message', run = function() msgAct({ 'Mark Message', 'Unmark Message' }, 'Mark Message', ctx) end },
  }
  local mType = ctx and detectMediaType(ctx.desc) or nil
  if mType == 'audio' then
    list[#list + 1] = { title = 'Save to Music', run = function() msgAct({ 'Save to Music' }, 'Save to Music', ctx) end }
  elseif mType == 'document' then
    list[#list + 1] = { title = 'Save to Downloads', run = function() msgAct({ 'Save to Downloads', 'Save to Download' }, 'Save to Downloads', ctx) end }
  elseif mType == 'gallery' then
    list[#list + 1] = { title = 'Save to Gallery', run = function() msgAct({ 'Save to Gallery' }, 'Save to Gallery', ctx) end }
  end
  list[#list + 1] = { title = 'Share', run = function() msgAct({ 'Share' }, 'Share', ctx) end }
  list[#list + 1] = { title = 'Play or pause', run = function() msgAct({ 'Play', 'Pause' }, 'Play', ctx, { silent = true }) end }
  list[#list + 1] = { title = 'Select', run = function() msgAct({ 'Select' }, 'Select', ctx) end }
  list[#list + 1] = { title = 'Open Voice Transcription', run = function() msgAct({ 'Open Voice Transcription', 'Voice Transcription' }, 'Voice Transcription', ctx, { exact = false }) end }
  list[#list + 1] = { title = 'Seek', run = function() msgAct({ 'Seek' }, 'Seek', ctx) end }
  list[#list + 1] = { title = 'Show sender', run = function() msgAct(nil, 'Show sender', ctx, { pattern = '^Show%s+.+', exclude = 'visuals' }) end }
  list[#list + 1] = { title = 'Report', run = function() msgAct({ 'Report' }, 'Report', ctx) end }
  return list
end

local function openMsgMenu(saved)
  local ctx = saved or captureRow(nil, isMsgRowFast)
  if not ctx and not findAcross(MSG_ANCHORS, true, true) then sf.playSound('beep') say('Focus a message first') return end
  local p = choose('Message Options', msgEntries(ctx))
  if p then pcall(sf.sleep, MENU_DELAY) p.run() end
end

-- ============================================================================
-- Unified Control Menu
-- ============================================================================

local function openControlMenu()
  local items = activeNodes(120)
  if isInsideChat(items) then
    local ctx = captureRow(nil, isMsgRowFast)
    local entries = {}
    local function add(t, fn) entries[#entries + 1] = { title = t, run = fn } end
    if audioOpen(items) then
      add('Audio: Play or pause', audioPlayPause)
      add('Audio: Rewind', function() mainTap({ 'Rewind' }, 'Rewind', { descOnly = true, role = 'image_button' }) end)
      add('Audio: Forward', function() mainTap({ 'Forward' }, 'Forward', { descOnly = true, role = 'image_button' }) end)
      add('Audio: Change playback speed', audioSpeed)
      add('Audio: Read status', audioStatus)
      add('Audio: Close player', function() mainTap({ 'Close audio player' }, 'Audio player closed', { descOnly = true, role = 'image_button' }) end)
    end
    if ctx then
      add('Message: Reply', function() msgAct({ 'Reply' }, 'Reply', ctx) end)
      add('Message: Open Voice Transcription', function() msgAct({ 'Open Voice Transcription', 'Voice Transcription' }, 'Voice Transcription', ctx, { exact = false }) end)
      add('Message: Play or pause', function() msgAct({ 'Play', 'Pause' }, 'Play', ctx, { silent = true }) end)
      add('Message: Edit', function() msgAct({ 'Edit' }, 'Edit', ctx) end)
      add('Message: Forward', function() msgAct({ 'Forward' }, 'Forward', ctx) end)
      add('Message: Save to Saved Messages', function() msgAct({ 'Save to Saved Messages' }, 'Save to Saved Messages', ctx) end)
      local mType = detectMediaType(ctx.desc)
      if mType == 'audio' then
        add('Message: Save to Music', function() msgAct({ 'Save to Music' }, 'Save to Music', ctx) end)
      elseif mType == 'document' then
        add('Message: Save to Downloads', function() msgAct({ 'Save to Downloads', 'Save to Download' }, 'Save to Downloads', ctx) end)
      elseif mType == 'gallery' then
        add('Message: Save to Gallery', function() msgAct({ 'Save to Gallery' }, 'Save to Gallery', ctx) end)
      end
      add('Message: Share', function() msgAct({ 'Share' }, 'Share', ctx) end)
      add('Message: All message options...', function() openMsgMenu(ctx) end)
    end
    add('Chat: More options menu...', openChatMoreMenu)
    add('Chat: Record or send voice message', recordOrSendVoice)
    add('Chat: Focus message box', function() mainTap({ 'Message' }, 'Message box', { role = 'edit_text' }) end)
    add('Chat: Attach media', function() mainTap({ 'Attach media' }, 'Attach media', { descOnly = true }) end)
    add('Chat: Emoji, stickers, and GIFs', function() mainTap({ 'Emoji, stickers, and GIFs' }, 'Emoji panel', { descOnly = true }) end)
    add('Chat: Bot commands', function() mainTap({ 'Bot commands' }, 'Bot commands', { descOnly = true }) end)
    add('Chat: Open profile', function() local n = chatHeaderNode() if n then activate(n, nil, 400) say('Opening profile') else sf.playSound('beep') say('Header not found') end end)
    add('Chat: Read header info', function() local _, d = chatHeaderNode() say(d or 'Header not found') end)
    add('Chat: Pinned message', function() mainTap({ 'Pinned Message' }, 'Pinned message', { textOnly = true }) end)
    add('Chat: Pinned message list', function() mainTap({ 'Pinned message list' }, 'Pinned message list', { descOnly = true }) end)
    add('Chat: Go back', function() mainTap({ 'Go back' }, 'Back', { descOnly = true }) end)
    local p = choose('blindGram Chat Menu', entries)
    if p then pcall(sf.sleep, MENU_DELAY) p.run() end
  else
    local sel = findSelBar() ~= nil
    local ctx = captureRow(nil, isChatRow)
    local isArch = ctx and string.find(string.lower(ctx.desc), '^archived chats') ~= nil
    local entries = {}
    local function add(t, fn) entries[#entries + 1] = { title = t, run = fn } end
    if sel or (ctx and not isArch) then
      add('Mute or unmute chat', function() mainBarAct({ 'Unmute', 'Mute' }, 'Mute toggle', ctx, true) end)
      add('Pin or unpin chat', function() mainPopupAct({ 'Unpin', 'Pin' }, 'Pin toggle', ctx) end)
      add('Mark as read or unread', function() mainPopupAct({ 'Mark as read', 'Mark as unread' }, 'Mark as read', ctx) end)
      add('Add to folder', function() mainPopupAct({ 'Add to folder', 'Remove from folder' }, 'Add to folder', ctx) end)
      add('Archive or unarchive chat', function() mainBarAct({ 'Archive', 'Unarchive' }, 'Archive', ctx, true) end)
      add('Preview chat', function() mainBarAct({ 'Preview' }, 'Preview', ctx, false) end)
      add('Delete from cache', function() mainPopupAct({ 'Delete from cache', 'Clear cache' }, 'Delete from cache', ctx) end)
      add('Delete chat', function() mainBarAct({ 'Delete' }, 'Delete', ctx, false) end)
      add('Select all chats', function() mainBarAct({ 'Select All' }, 'Select All', ctx, false) end)
      if sel then
        add('Close selection mode', function()
          local b = findSelBar()
          local c = b and findIn(b, { 'Close' }, true, false)
          if c then activate(c, function() return findSelBar() == nil end, 700) say('Selection closed') end
        end)
      end
    end
    add('Switch chat folder', switchFolder)
    add('Search chats', function() mainTap({ 'Search Chats', 'Search' }, 'Search Chats', { role = 'edit_text' }) end)
    add('New message', function() mainTap({ 'New Message' }, 'New Message', { descOnly = true }) end)
    add('Post story', function() mainTap({ 'Post Story' }, 'Post Story', { descOnly = true }) end)
    add('Open Archived Chats', function()
      for _, n in ipairs(activeNodes()) do
        if isChatRow(n) and string.find(string.lower(trim(n.contentDescription)), '^archived chats') then
          activate(n, nil, 400) say('Archived Chats') return
        end
      end
      sf.playSound('beep') say('Archived Chats not visible')
    end)
    add('Main menu (More options)', function() mainTap({ 'More options' }, 'More options', { descOnly = true }) end)
    add('Switch bottom tab...', openTabsMenu)
    local p = choose('blindGram Main Menu', entries)
    if p then pcall(sf.sleep, MENU_DELAY) p.run() end
  end
end

-- ============================================================================
-- Hooks & Command Bindings (24 commands)
-- ============================================================================

if type(sf.onFocus) == 'function' then
  pcall(sf.onFocus, function() if sf.clock() < st.muteUntil then return false end end)
end
if type(sf.onSpeech) == 'function' then
  pcall(sf.onSpeech, function() if sf.clock() < st.muteUntil then return false end end)
end

sf.onActions(function(item)
  if not item then return nil end

  if isMsgRowFast(item) then
    local cx, cy = centerOf(item)
    local ctx = { row = item, desc = labelOf(item), bounds = boundsOf(item), cx = cx, cy = cy }
    local out = {}
    for i, e in ipairs(msgEntries(ctx)) do
      local fn = function() pcall(sf.sleep, 100) e.run() end
      out[i] = {
        id = 'bg_msg_' .. tostring(i),
        title = e.title,
        label = e.title,
        run = fn,
        action = fn,
        onClick = fn,
      }
    end
    return out
  end

  local cRow = findRow(item, isChatRow)
  if cRow and not string.find(string.lower(trim(cRow.contentDescription)), '^archived chats') then
    local ctx = captureRow(cRow, isChatRow)
    local function d(fn) return function() pcall(sf.sleep, 100) fn() end end
    local raw = {
      { title = 'Mute or unmute', run = d(function() mainBarAct({ 'Unmute', 'Mute' }, 'Mute toggle', ctx, true) end) },
      { title = 'Pin or unpin', run = d(function() mainPopupAct({ 'Unpin', 'Pin' }, 'Pin toggle', ctx) end) },
      { title = 'Mark as read or unread', run = d(function() mainPopupAct({ 'Mark as read', 'Mark as unread' }, 'Mark as read', ctx) end) },
      { title = 'Add to folder', run = d(function() mainPopupAct({ 'Add to folder', 'Remove from folder' }, 'Add to folder', ctx) end) },
      { title = 'Archive or unarchive', run = d(function() mainBarAct({ 'Archive', 'Unarchive' }, 'Archive', ctx, true) end) },
      { title = 'Preview chat', run = d(function() mainBarAct({ 'Preview' }, 'Preview', ctx, false) end) },
      { title = 'Delete from cache', run = d(function() mainPopupAct({ 'Delete from cache', 'Clear cache' }, 'Delete from cache', ctx) end) },
      { title = 'Delete chat', run = d(function() mainBarAct({ 'Delete' }, 'Delete', ctx, false) end) },
      { title = 'Select all chats', run = d(function() mainBarAct({ 'Select All' }, 'Select All', ctx, false) end) },
    }
    local out = {}
    for i, e in ipairs(raw) do
      out[i] = { id = 'bg_chat_' .. tostring(i), title = e.title, label = e.title, run = e.run, action = e.run, onClick = e.run }
    end
    return out
  end

  return nil
end)

sf.onCommand('bgMenu', openControlMenu)
sf.onCommand('bgMsgMenu', function() openMsgMenu(nil) end)
sf.onCommand('bgChatMoreMenu', openChatMoreMenu)
sf.onCommand('bgTabsMenu', openTabsMenu)
sf.onCommand('bgToggleMute', function() if isInsideChat() then chatMoreAct({ 'Unmute', 'Mute' }, 'Mute toggle', true) else mainBarAct({ 'Unmute', 'Mute' }, 'Mute toggle', nil, true) end end)
sf.onCommand('bgTogglePin', function() if isInsideChat() then msgAct({ 'Pin', 'Unpin' }, 'Pin', nil) else mainPopupAct({ 'Unpin', 'Pin' }, 'Pin toggle', nil) end end)
sf.onCommand('bgDelete', function() if isInsideChat() then msgAct({ 'Delete' }, 'Delete', nil) else mainBarAct({ 'Delete' }, 'Delete', nil, false) end end)
sf.onCommand('bgSearch', function() if isInsideChat() then chatMoreAct({ 'Search' }, 'Search', true) else mainTap({ 'Search Chats', 'Search' }, 'Search Chats', { role = 'edit_text' }) end end)
sf.onCommand('bgArchive', function() mainBarAct({ 'Archive', 'Unarchive' }, 'Archive', nil, true) end)
sf.onCommand('bgToggleRead', function() mainPopupAct({ 'Mark as read', 'Mark as unread' }, 'Mark as read', nil) end)
sf.onCommand('bgSwitchFolder', switchFolder)
sf.onCommand('bgNewMessage', function() mainTap({ 'New Message' }, 'New Message', { descOnly = true }) end)
sf.onCommand('bgAudioPlayPause', audioPlayPause)
sf.onCommand('bgAudioRewind', function() mainTap({ 'Rewind' }, 'Rewind', { descOnly = true, role = 'image_button' }) end)
sf.onCommand('bgAudioForward', function() mainTap({ 'Forward' }, 'Forward', { descOnly = true, role = 'image_button' }) end)
sf.onCommand('bgAudioSpeed', audioSpeed)
sf.onCommand('bgAudioClose', function() mainTap({ 'Close audio player' }, 'Audio player closed', { descOnly = true, role = 'image_button' }) end)
sf.onCommand('bgFocusMessageBox', function() mainTap({ 'Message' }, 'Message box', { role = 'edit_text' }) end)
sf.onCommand('bgAttachMedia', function() mainTap({ 'Attach media' }, 'Attach media', { descOnly = true }) end)
sf.onCommand('bgRecordVoice', recordOrSendVoice)
sf.onCommand('bgMsgReply', function() msgAct({ 'Reply' }, 'Reply', nil) end)
sf.onCommand('bgMsgTranscribe', function() msgAct({ 'Open Voice Transcription', 'Voice Transcription' }, 'Voice Transcription', nil, { exact = false }) end)
sf.onCommand('bgMsgForward', function() msgAct({ 'Forward' }, 'Forward', nil) end)
sf.onCommand('bgMsgShare', function() msgAct({ 'Share' }, 'Share', nil) end)
