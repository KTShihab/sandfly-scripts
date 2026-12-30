local manifest = {
  id = 'kts-mark-copy',
  name = 'KTS Mark & Copy',
  version = '1.2',
  author = 'Shihabudheen K.T',
  minApiVersion = 8,
  testedApiVersion = 8,
  description = 'Copies a long stretch of text from any app or web page. Set a start mark where the text begins, read or swipe on to where it ends, and set the end mark: everything between them is copied. It works past the bottom of the screen, so a long page can be marked while it scrolls, and the clipboard append is reliable on Android 10 to 16.\n\nFeatures:\n- Start mark and end mark, then copy everything between them\n- Swipe or continuous reading capture across a long page\n- Mark a range that fits on one screen, without scrolling\n- Append more text to what is already copied\n- A preview of the marked text before it is copied\n- Settings for capture mode, line separator and text extraction',
  permissions = { 'screen', 'speech', 'clipboard', 'input', 'dialogs' },
  settings = {
    {
      key = 'captureMode',
      type = 'list',
      title = 'Capture mode',
      default = 'smart',
      options = {
        { value = 'smart', label = 'Smart (Swipes + Jump & scroll range)' },
        { value = 'visited', label = 'Focused items only' },
        { value = 'screen_range', label = 'Screen & scroll range' },
      },
    },
    {
      key = 'separator',
      type = 'list',
      title = 'Line separator',
      default = 'newline',
      options = {
        { value = 'newline', label = 'New line' },
        { value = 'blankline', label = 'Blank line (Paragraphs)' },
        { value = 'space', label = 'Space' },
      },
    },
    {
      key = 'textMode',
      type = 'list',
      title = 'Text extraction',
      default = 'clean',
      options = {
        { value = 'clean', label = 'Clean text (Without role labels)' },
        { value = 'spoken', label = 'Exact spoken text' },
      },
    },
    { key = 'enableReadingControl', type = 'switch', title = 'Show Mark & Copy in Reading controls', default = true },
    { key = 'dedupeAdjacent', type = 'switch', title = 'Skip duplicate adjacent text', default = true },
    { key = 'soundFeedback', type = 'switch', title = 'Sound feedback on mark & copy', default = true },
  },
  readingControls = {
    { id = 'kts_mark_copy', title = 'Mark & Copy' },
  },
  commands = {
    { id = 'markToggle', title = 'Start / End mark & copy' },
    { id = 'markStart', title = 'Set start mark' },
    { id = 'markEnd', title = 'Set end mark & copy' },
    { id = 'markAppend', title = 'End mark & append to clipboard' },
    { id = 'markAppendFocused', title = 'Append focused item to clipboard' },
    { id = 'markCancel', title = 'Cancel active mark' },
    { id = 'markPreview', title = 'Preview marked text' },
    { id = 'markMenu', title = 'Open Mark & Copy menu' },
  },
}

-- ============================================================================
-- Configuration & State
-- ============================================================================

local MAX_TREE_NODES = 650
local MAX_TREE_MS = 350
local MAX_PREVIEW_CHARS = 19500
local MAX_STORAGE_BUFFER_BYTES = 200000
local STORAGE_LAST_COPIED_KEY = 'kts_mc_last_copied_v1'

local function getSetting(key, fallback)
  if sf.settings and type(sf.settings.get) == 'function' then
    local ok, val = pcall(sf.settings.get, key)
    if ok and val ~= nil then
      return val
    end
  end
  return fallback
end

local cfg = {
  captureMode = getSetting('captureMode', 'smart'),
  separator = getSetting('separator', 'newline'),
  textMode = getSetting('textMode', 'clean'),
  enableReadingControl = getSetting('enableReadingControl', true) ~= false,
  dedupeAdjacent = getSetting('dedupeAdjacent', true) ~= false,
  soundFeedback = getSetting('soundFeedback', true) ~= false,
}

local function loadStoredCopyBuffer()
  if sf.storage and type(sf.storage.get) == 'function' then
    local ok, val = pcall(sf.storage.get, STORAGE_LAST_COPIED_KEY, '')
    if ok and type(val) == 'string' then
      return val
    end
  end
  return ''
end

local mark = {
  active = false,
  packageName = nil,
  windowId = nil,
  startMeta = nil,
  focusBuffer = {},
  scrollBuffer = {},
  scrollCount = 0,
  lastCopied = loadStoredCopyBuffer(),
  lastFocusedMeta = nil,
}

local ROLE_SUFFIXES = {
  button = 'button',
  link = 'link',
  heading = 'heading',
  image = 'image',
  check_box = 'check box',
  switch = 'switch',
  radio_button = 'radio button',
  tab = 'tab',
  edit_text = 'edit box',
}

-- ============================================================================
-- Utility Helpers
-- ============================================================================

local function trim(s)
  if type(s) ~= 'string' then return '' end
  return (s:match('^%s*(.-)%s*$'))
end

local function cleanText(s)
  if type(s) ~= 'string' then return '' end
  s = s:gsub('\226\128[\139-\143\170-\174]', '')
  s = s:gsub('\226\129[\166-\169]', '')
  s = s:gsub('\226\128\175', ' ')
  s = s:gsub('\194\160', ' ')
  s = s:gsub('\r\n', '\n')
  return trim(s)
end

local function utf8Count(s)
  if type(s) ~= 'string' or s == '' then return 0 end
  if utf8 and type(utf8.len) == 'function' then
    local ok, n = pcall(utf8.len, s)
    if ok and type(n) == 'number' then
      return n
    end
  end
  return #s
end

local function getSeparatorString()
  if cfg.separator == 'blankline' then
    return '\n\n'
  elseif cfg.separator == 'space' then
    return ' '
  end
  return '\n'
end

local function saveCopyBuffer(text)
  mark.lastCopied = type(text) == 'string' and text or ''
  if sf.storage and type(sf.storage.set) == 'function' then
    if mark.lastCopied == '' then
      pcall(sf.storage.remove, STORAGE_LAST_COPIED_KEY)
    elseif #mark.lastCopied <= MAX_STORAGE_BUFFER_BYTES then
      pcall(sf.storage.set, STORAGE_LAST_COPIED_KEY, mark.lastCopied)
    else
      pcall(sf.storage.remove, STORAGE_LAST_COPIED_KEY)
    end
  end
end

local function getExistingTextForAppend()
  -- 1. Try reading the system clipboard first (works when Android allows it)
  local okGet, clip = pcall(sf.clipboard.get)
  if okGet and type(clip) == 'string' and trim(clip) ~= '' then
    return clip, 'clipboard'
  end

  -- 2. Fallback to our in-memory copy buffer (reliable on Android 10-16)
  if type(mark.lastCopied) == 'string' and trim(mark.lastCopied) ~= '' then
    return mark.lastCopied, 'buffer'
  end

  -- 3. Fallback to persisted storage buffer (survives reloads/app switches)
  local stored = loadStoredCopyBuffer()
  if trim(stored) ~= '' then
    mark.lastCopied = stored
    return stored, 'storage'
  end

  return nil, 'none'
end

local function copyBounds(b)
  if type(b) ~= 'table' then return nil end
  return {
    left = b.left or 0,
    top = b.top or 0,
    right = b.right or 0,
    bottom = b.bottom or 0,
  }
end

local function sameBounds(a, b)
  if not a or not b then return false end
  return a.left == b.left and a.top == b.top and a.right == b.right and a.bottom == b.bottom
end

local function playCue(name)
  if cfg.soundFeedback and type(sf.playSound) == 'function' then
    pcall(sf.playSound, name)
  end
end

local function say(text)
  if text and text ~= '' then
    pcall(function() sf.speak(text, { interrupt = true }) end)
  end
end

local function stripRoleSuffix(spoken, role)
  local s = cleanText(spoken)
  if s == '' or not role then return s end
  local suffix = ROLE_SUFFIXES[role]
  if not suffix then return s end
  local lower = s:lower()
  local tail = ', ' .. suffix
  if #lower > #tail and lower:sub(-#tail) == tail then
    return trim(s:sub(1, #s - #tail))
  end
  return s
end

local function extractNodeText(item, spokenText)
  if not item then
    return cleanText(spokenText or '')
  end

  if cfg.textMode == 'spoken' then
    local sp = cleanText(spokenText or '')
    if sp ~= '' then return sp end
  end

  local t = cleanText(item.text or '')
  if t ~= '' then return t end

  local d = cleanText(item.contentDescription or '')
  if d ~= '' then return d end

  if spokenText and spokenText ~= '' then
    return stripRoleSuffix(spokenText, item.role)
  end

  return ''
end

local function makeMeta(item, spokenText)
  if not item then return nil end
  return {
    text = extractNodeText(item, spokenText),
    uniqueId = item.uniqueId or '',
    id = item.id or '',
    role = item.role or '',
    packageName = item.packageName or '',
    windowId = item.windowId or 0,
    bounds = copyBounds(item.bounds),
  }
end

local function isSameEntryExact(a, b)
  if not a or not b then return false end
  if a.uniqueId ~= '' and b.uniqueId ~= '' then
    return a.uniqueId == b.uniqueId and a.windowId == b.windowId
  end
  return a.windowId == b.windowId
    and a.id == b.id
    and a.text == b.text
    and sameBounds(a.bounds, b.bounds)
end

local function isSameEntryLogical(a, b)
  if not a or not b then return false end
  if a.uniqueId ~= '' and b.uniqueId ~= '' then
    return a.uniqueId == b.uniqueId
  end
  return a.id == b.id and a.role == b.role and a.text == b.text
end

-- ============================================================================
-- Screen Tree Reader & Scroll Stitcher (Runs only in Tasks, never in onFocus)
-- ============================================================================

local function collectChildText(node, limitDepth)
  if not node or limitDepth <= 0 then return '' end
  local okC, children = pcall(function() return node:children() end)
  if not okC or type(children) ~= 'table' or #children == 0 then
    return ''
  end

  local parts = {}
  local last = nil
  for _, child in ipairs(children) do
    if child and child.visible ~= false then
      local t = cleanText(child.text or '')
      if t == '' then t = cleanText(child.contentDescription or '') end
      if t == '' then
        t = collectChildText(child, limitDepth - 1)
      end
      if t ~= '' and t ~= last then
        parts[#parts + 1] = t
        last = t
      end
    end
  end
  return table.concat(parts, ' ')
end

local function scanScreenReadable(maxMs)
  local root = nil
  local okR, r = pcall(sf.screen.root)
  if okR then root = r end
  if not root then return {} end

  local deadline = sf.clock() + (maxMs or MAX_TREE_MS)
  local visited = 0

  local function walk(node)
    if not node or visited >= MAX_TREE_NODES or sf.clock() >= deadline then
      return {}
    end
    visited = visited + 1
    if node.visible == false then
      return {}
    end

    local ownText = cleanText(node.text or '')
    if ownText == '' then
      ownText = cleanText(node.contentDescription or '')
    end

    local childCount = node.childCount or 0
    if childCount == 0 then
      if ownText ~= '' then
        local m = makeMeta(node, ownText)
        m.text = ownText
        return { m }
      end
      return {}
    end

    local okC, children = pcall(function() return node:children() end)
    local sub = {}
    if okC and type(children) == 'table' then
      for _, child in ipairs(children) do
        if visited >= MAX_TREE_NODES or sf.clock() >= deadline then break end
        local childEntries = walk(child)
        for _, ce in ipairs(childEntries) do
          sub[#sub + 1] = ce
        end
      end
    end

    if ownText == '' then
      return sub
    end

    if #sub == 0 then
      local m = makeMeta(node, ownText)
      m.text = ownText
      return { m }
    end

    local subTexts = {}
    for _, ce in ipairs(sub) do
      subTexts[#subTexts + 1] = ce.text
    end
    local joinedSub = cleanText(table.concat(subTexts, ' '))
    local lowerOwn = ownText:lower()
    local lowerSub = joinedSub:lower()

    if lowerOwn == lowerSub or (#sub == 1 and lowerOwn == sub[1].text:lower()) then
      return sub
    end
    if lowerSub:find(lowerOwn, 1, true) then
      return sub
    end
    if lowerOwn:find(lowerSub, 1, true) then
      local m = makeMeta(node, ownText)
      m.text = ownText
      return { m }
    end

    local out = {}
    local m = makeMeta(node, ownText)
    m.text = ownText
    out[1] = m
    for _, ce in ipairs(sub) do
      out[#out + 1] = ce
    end
    return out
  end

  return walk(root)
end

local function findMetaIndex(list, target, fromEnd)
  if not list or not target then return nil end

  if fromEnd then
    for i = #list, 1, -1 do
      if isSameEntryExact(list[i], target) then return i end
    end
  else
    for i = 1, #list do
      if isSameEntryExact(list[i], target) then return i end
    end
  end

  if fromEnd then
    for i = #list, 1, -1 do
      if isSameEntryLogical(list[i], target) then return i end
    end
  else
    for i = 1, #list do
      if isSameEntryLogical(list[i], target) then return i end
    end
  end

  if target.text ~= '' then
    local lowerTarget = target.text:lower()
    if fromEnd then
      for i = #list, 1, -1 do
        local lt = list[i].text:lower()
        if lt == lowerTarget or (lt ~= '' and (#lt >= 8) and (lowerTarget:find(lt, 1, true) or lt:find(lowerTarget, 1, true))) then
          return i
        end
      end
    else
      for i = 1, #list do
        local lt = list[i].text:lower()
        if lt == lowerTarget or (lt ~= '' and (#lt >= 8) and (lowerTarget:find(lt, 1, true) or lt:find(lowerTarget, 1, true))) then
          return i
        end
      end
    end
  end

  return nil
end

local function seedScrollBuffer(startMeta)
  local tree = scanScreenReadable(280)
  mark.scrollBuffer = {}
  if #tree == 0 then
    if startMeta and startMeta.text ~= '' then
      mark.scrollBuffer[1] = startMeta
    end
    return
  end

  local startIdx = findMetaIndex(tree, startMeta, false)
  if startIdx then
    for i = startIdx, #tree do
      mark.scrollBuffer[#mark.scrollBuffer + 1] = tree[i]
    end
  else
    if startMeta and startMeta.text ~= '' then
      mark.scrollBuffer[1] = startMeta
    end
  end
end

local function stitchScrollSnapshot(snapshot)
  if not snapshot or #snapshot == 0 then return end
  if #mark.scrollBuffer == 0 then
    for _, entry in ipairs(snapshot) do
      mark.scrollBuffer[#mark.scrollBuffer + 1] = entry
    end
    return
  end

  local tailStart = math.max(1, #mark.scrollBuffer - 45)
  local matchSnapIdx = nil

  for bi = #mark.scrollBuffer, tailStart, -1 do
    local bEntry = mark.scrollBuffer[bi]
    for si = #snapshot, 1, -1 do
      if isSameEntryLogical(bEntry, snapshot[si]) then
        matchSnapIdx = si
        break
      end
    end
    if matchSnapIdx then break end
  end

  if matchSnapIdx then
    for si = matchSnapIdx + 1, #snapshot do
      mark.scrollBuffer[#mark.scrollBuffer + 1] = snapshot[si]
    end
  else
    for _, entry in ipairs(snapshot) do
      mark.scrollBuffer[#mark.scrollBuffer + 1] = entry
    end
  end
end

-- ============================================================================
-- Buffer Assembly & Core Mark Operations
-- ============================================================================

local function buildTextFromEntries(entries)
  if not entries or #entries == 0 then return '', 0 end

  local lines = {}
  local prevLower = nil

  for _, entry in ipairs(entries) do
    local t = cleanText(entry and entry.text or '')
    if t ~= '' then
      local lower = t:lower()
      if not cfg.dedupeAdjacent or lower ~= prevLower then
        lines[#lines + 1] = t
        prevLower = lower
      end
    end
  end

  return table.concat(lines, getSeparatorString()), #lines
end

local function getFocusedNodeAndMeta(eventNode)
  local node = eventNode
  if not node then
    local ok, foc = pcall(sf.screen.focused)
    if ok then node = foc end
  end

  if not node then
    return nil, mark.lastFocusedMeta
  end

  local meta = makeMeta(node, nil)

  if meta.text == '' then
    local childTxt = collectChildText(node, 4)
    if childTxt ~= '' then
      meta.text = childTxt
    else
      local okLast, lastSaid = pcall(sf.speech.last)
      if okLast and type(lastSaid) == 'string' and lastSaid ~= '' then
        meta.text = stripRoleSuffix(lastSaid, node.role)
      end
    end
  end

  return node, meta
end

local function resetMarkState()
  mark.active = false
  mark.packageName = nil
  mark.windowId = nil
  mark.startMeta = nil
  mark.focusBuffer = {}
  mark.scrollBuffer = {}
  mark.scrollCount = 0
end

local function startMark(eventNode)
  local _, meta = getFocusedNodeAndMeta(eventNode)
  if not meta then
    playCue('beep')
    say('Focus an item first')
    return
  end

  local appPkg = meta.packageName
  if appPkg == '' then
    local okApp, app = pcall(sf.app)
    if okApp and app and app.package then
      appPkg = app.package
    end
  end

  mark.active = true
  mark.packageName = appPkg
  mark.windowId = meta.windowId
  mark.startMeta = meta
  mark.focusBuffer = {}
  mark.scrollBuffer = {}
  mark.scrollCount = 0

  if meta.text ~= '' then
    mark.focusBuffer[1] = meta
  end

  if cfg.captureMode ~= 'visited' then
    seedScrollBuffer(meta)
  end

  playCue('click')
  say('Start mark set')
end

local function resolveEntriesToEnd(endMeta)
  local focusList = {}
  for i, e in ipairs(mark.focusBuffer) do
    focusList[i] = e
  end

  if endMeta and endMeta.text ~= '' then
    local last = focusList[#focusList]
    if not last or not isSameEntryExact(last, endMeta) then
      focusList[#focusList + 1] = endMeta
    end
  end

  if cfg.captureMode == 'visited' then
    return focusList
  end

  local curTree = scanScreenReadable(MAX_TREE_MS)
  if #curTree > 0 and mark.startMeta and endMeta then
    local sIdx = findMetaIndex(curTree, mark.startMeta, false)
    local eIdx = findMetaIndex(curTree, endMeta, true)
    if sIdx and eIdx then
      local lo = math.min(sIdx, eIdx)
      local hi = math.max(sIdx, eIdx)
      local slice = {}
      for i = lo, hi do
        slice[#slice + 1] = curTree[i]
      end
      if cfg.captureMode == 'screen_range' or #slice > #focusList then
        return slice
      end
    end
  end

  if #curTree > 0 then
    stitchScrollSnapshot(curTree)
  end

  if #mark.scrollBuffer > 0 then
    local endIdx = endMeta and findMetaIndex(mark.scrollBuffer, endMeta, true) or #mark.scrollBuffer
    if endIdx and endIdx >= 1 then
      local stitched = {}
      for i = 1, endIdx do
        stitched[#stitched + 1] = mark.scrollBuffer[i]
      end
      if cfg.captureMode == 'screen_range' then
        return stitched
      end
      if cfg.captureMode == 'smart' and mark.scrollCount > 0 and #focusList <= 2 and #stitched > #focusList then
        return stitched
      end
    end
  end

  return focusList
end

local function writeClipboardWithMode(newText, itemCount, appendMode)
  local finalText = newText
  local appendedToExisting = false

  if appendMode then
    local existing, source = getExistingTextForAppend()
    if existing and trim(existing) ~= '' then
      finalText = existing .. getSeparatorString() .. newText
      appendedToExisting = true
      sf.log.info('Appended using source: ' .. source)
    else
      sf.log.warn('Append requested but both clipboard and saved buffer were empty')
    end
  end

  local okSet, err = pcall(sf.clipboard.set, finalText)
  if not okSet then
    playCue('beep')
    say('Could not copy to clipboard')
    sf.log.error('Clipboard set failed: ' .. tostring(err))
    return false
  end

  saveCopyBuffer(finalText)
  playCue('end')

  local itemWord = itemCount == 1 and 'item' or 'items'
  local totalChars = utf8Count(finalText)

  if appendMode then
    if appendedToExisting then
      say('Appended ' .. itemCount .. ' ' .. itemWord .. '. Total ' .. totalChars .. ' characters')
    else
      say('No previous text found. Copied ' .. itemCount .. ' ' .. itemWord .. ', ' .. totalChars .. ' characters')
    end
  else
    say('Copied ' .. itemCount .. ' ' .. itemWord .. ', ' .. totalChars .. ' characters')
  end

  return true
end

local function finishMark(eventNode, appendMode)
  if not mark.active then
    playCue('beep')
    say('No start mark set')
    return
  end

  local _, endMeta = getFocusedNodeAndMeta(eventNode)
  local entries = resolveEntriesToEnd(endMeta)
  local text, count = buildTextFromEntries(entries)

  resetMarkState()

  if text == '' then
    playCue('beep')
    say('Nothing to copy')
    return
  end

  writeClipboardWithMode(text, count, appendMode)
end

local function toggleMark(eventNode)
  if mark.active then
    finishMark(eventNode, false)
  else
    startMark(eventNode)
  end
end

local function cancelMark()
  if not mark.active then
    say('No active mark')
    return
  end
  resetMarkState()
  playCue('beep')
  say('Mark cancelled')
end

local function previewMarked(eventNode)
  local text, count
  if mark.active then
    local _, endMeta = getFocusedNodeAndMeta(eventNode)
    local entries = resolveEntriesToEnd(endMeta)
    text, count = buildTextFromEntries(entries)
  else
    text = mark.lastCopied
    count = text ~= '' and 1 or 0
  end

  if not text or text == '' then
    say('No marked text to preview')
    return
  end

  local chars = utf8Count(text)
  local title = mark.active
    and ('Marked preview (' .. count .. ' items, ' .. chars .. ' chars)')
    or ('Last copied (' .. chars .. ' chars)')

  local shown = text
  if #shown > MAX_PREVIEW_CHARS then
    shown = shown:sub(1, MAX_PREVIEW_CHARS) .. '\n\n[Preview truncated at 20,000 bytes. Full text is saved on clipboard.]'
  end

  pcall(sf.ui.text, title, shown)
end

local function copyFocusedOnly(eventNode, appendMode)
  local _, meta = getFocusedNodeAndMeta(eventNode)
  if not meta or meta.text == '' then
    playCue('beep')
    say('No text on focused item')
    return
  end
  writeClipboardWithMode(meta.text, 1, appendMode == true)
end

local function openMarkMenu(eventNode)
  local choices = {}
  if mark.active then
    local n = #mark.focusBuffer
    choices[#choices + 1] = { value = 'end_copy', label = 'End mark & copy (' .. n .. ' focused)' }
    choices[#choices + 1] = { value = 'end_append', label = 'End mark & append to clipboard' }
    choices[#choices + 1] = { value = 'preview', label = 'Preview marked text' }
    choices[#choices + 1] = { value = 'restart', label = 'Reset start mark here' }
    choices[#choices + 1] = { value = 'cancel', label = 'Cancel mark' }
  else
    choices[#choices + 1] = { value = 'start', label = 'Start mark here' }
    choices[#choices + 1] = { value = 'copy_one', label = 'Copy focused item only' }
    choices[#choices + 1] = { value = 'append_one', label = 'Append focused item to clipboard' }
    if mark.lastCopied ~= '' then
      choices[#choices + 1] = { value = 'preview_last', label = 'Preview last copied text (' .. utf8Count(mark.lastCopied) .. ' chars)' }
      choices[#choices + 1] = { value = 'recopy_last', label = 'Re-copy saved text to clipboard' }
      choices[#choices + 1] = { value = 'clear_saved', label = 'Clear saved copy buffer' }
    end
  end

  local modeLabel = cfg.captureMode == 'smart' and 'Smart'
    or (cfg.captureMode == 'visited' and 'Focused only' or 'Screen range')
  choices[#choices + 1] = { value = 'cycle_mode', label = 'Capture mode: ' .. modeLabel }

  local ok, choice = pcall(sf.ui.choose, 'Mark & Copy', choices)
  if not ok or not choice then return end

  if choice == 'start' or choice == 'restart' then
    startMark(eventNode)
  elseif choice == 'end_copy' then
    finishMark(eventNode, false)
  elseif choice == 'end_append' then
    finishMark(eventNode, true)
  elseif choice == 'cancel' then
    cancelMark()
  elseif choice == 'preview' or choice == 'preview_last' then
    previewMarked(eventNode)
  elseif choice == 'copy_one' then
    copyFocusedOnly(eventNode, false)
  elseif choice == 'append_one' then
    copyFocusedOnly(eventNode, true)
  elseif choice == 'recopy_last' then
    if mark.lastCopied ~= '' then
      pcall(sf.clipboard.set, mark.lastCopied)
      playCue('end')
      say('Re-copied ' .. utf8Count(mark.lastCopied) .. ' characters')
    end
  elseif choice == 'clear_saved' then
    saveCopyBuffer('')
    playCue('beep')
    say('Saved copy buffer cleared')
  elseif choice == 'cycle_mode' then
    local nextMode = cfg.captureMode == 'smart' and 'visited'
      or (cfg.captureMode == 'visited' and 'screen_range' or 'smart')
    cfg.captureMode = nextMode
    pcall(sf.settings.set, 'captureMode', nextMode)
    local lbl = nextMode == 'smart' and 'Smart mode'
      or (nextMode == 'visited' and 'Focused items only mode' or 'Screen and scroll range mode')
    say(lbl)
  end
end

-- ============================================================================
-- Hooks, Reading Control & Commands
-- ============================================================================

sf.onSettingChange(function(key, value)
  if key == 'captureMode' or key == 'separator' or key == 'textMode' then
    cfg[key] = value
  elseif key == 'enableReadingControl' or key == 'dedupeAdjacent' or key == 'soundFeedback' then
    cfg[key] = value ~= false
  end
end)

sf.onFocus(function(item, spokenText)
  if not item then return end

  local meta = makeMeta(item, spokenText)
  mark.lastFocusedMeta = meta

  if not mark.active then return end

  if mark.packageName and mark.packageName ~= '' and meta.packageName ~= '' and meta.packageName ~= mark.packageName then
    return
  end

  if meta.text == '' and (item.childCount or 0) > 0 then
    local snap = item
    sf.setTimeout(function()
      if not mark.active then return end
      local txt = collectChildText(snap, 4)
      if txt ~= '' then
        meta.text = txt
        local buf = mark.focusBuffer
        local last = buf[#buf]
        if not last or not isSameEntryExact(last, meta) then
          buf[#buf + 1] = meta
        end
      end
    end, 0)
    return
  end

  if meta.text == '' then return end

  local buf = mark.focusBuffer
  local n = #buf

  if n >= 1 and isSameEntryExact(buf[n], meta) then
    return
  end

  if n >= 2 and isSameEntryExact(buf[n - 1], meta) then
    buf[n] = nil
    return
  end

  buf[n + 1] = meta
end)

sf.onScroll(function(event)
  if not mark.active or cfg.captureMode == 'visited' then return end
  if mark.packageName and mark.packageName ~= '' and event and event.package and event.package ~= mark.packageName then
    return
  end
  mark.scrollCount = mark.scrollCount + 1
  local snapshot = scanScreenReadable(260)
  stitchScrollSnapshot(snapshot)
end)

sf.onReadingControl('kts_mark_copy', function(item)
  if not cfg.enableReadingControl or not item then return nil end

  if mark.active then
    local count = #mark.focusBuffer
    return {
      { title = 'End mark & copy (' .. count .. ' items)', run = function(node) finishMark(node, false) end },
      { title = 'End mark & append to clipboard', run = function(node) finishMark(node, true) end },
      { title = 'Preview marked text', run = function(node) previewMarked(node) end },
      { title = 'Cancel mark', run = function() cancelMark() end },
      { title = 'Reset start mark here', run = function(node) startMark(node) end },
    }
  end

  return {
    { title = 'Start mark here', run = function(node) startMark(node) end },
    { title = 'Copy focused item', run = function(node) copyFocusedOnly(node, false) end },
    { title = 'Append focused item', run = function(node) copyFocusedOnly(node, true) end },
    { title = 'Open Mark & Copy menu', run = function(node) openMarkMenu(node) end },
  }
end)

sf.onCommand('markToggle', function(e) toggleMark(e and e.node) end)
sf.onCommand('markStart', function(e) startMark(e and e.node) end)
sf.onCommand('markEnd', function(e) finishMark(e and e.node, false) end)
sf.onCommand('markAppend', function(e) finishMark(e and e.node, true) end)
sf.onCommand('markAppendFocused', function(e) copyFocusedOnly(e and e.node, true) end)
sf.onCommand('markCancel', function() cancelMark() end)
sf.onCommand('markPreview', function(e) previewMarked(e and e.node) end)
sf.onCommand('markMenu', function(e) openMarkMenu(e and e.node) end)
