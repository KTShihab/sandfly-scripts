local manifest = {
  id = 'kts-instant-malayalam-translator',
  name = 'KTS Instant Translator',
  version = '2.3',
  author = 'Shihabudheen K.T',
  minApiVersion = 8,
  testedApiVersion = 8,
  description = 'Translates text without leaving the app you are in. It reads the focused text or the clipboard, translates it, and reads the translation out. Any language can go to Malayalam, Malayalam or any language can go to English, or it can pick the direction itself.\n\nFeatures:\n- Translate the focused text to Malayalam or to English, or let it choose\n- Translate the clipboard either way\n- Show the last translation again\n- A choice of translation engine\n- Copy the translation to the clipboard, or speak it in the right voice\n- Long translations in a window of their own\n- A reading control with the translate actions',
  permissions = { 'screen', 'speech', 'network', 'clipboard', 'input', 'dialogs' },
  settings = {
    {
      key = 'engine',
      type = 'list',
      title = 'Translation engine',
      default = 'google_first',
      options = {
        { value = 'google_first', label = 'Google Translate (SandFly fallback)' },
        { value = 'sandfly_first', label = 'SandFly built-in (Google fallback)' },
        { value = 'sandfly_only', label = 'SandFly built-in only' },
      },
    },
    { key = 'copyToClipboard', type = 'switch', title = 'Auto-copy translation to clipboard', default = false },
    { key = 'autoSpeechLang', type = 'switch', title = 'Switch TTS voice language automatically', default = true },
    { key = 'showDialogLong', type = 'switch', title = 'Open dialog for very long translations', default = false },
    { key = 'enableReadingControl', type = 'switch', title = 'Show Translate in Reading controls', default = true },
    { key = 'soundFeedback', type = 'switch', title = 'Sound feedback', default = true },
  },
  readingControls = {
    { id = 'kts_translate', title = 'Translate' },
  },
  commands = {
    { id = 'translateToMalayalam', title = 'Translate to Malayalam (Any language)' },
    { id = 'translateToEnglish', title = 'Translate to English (Malayalam to English)' },
    { id = 'translateSmart', title = 'Smart translate (Malayalam / English auto)' },
    { id = 'translateClipboardToMalayalam', title = 'Translate clipboard to Malayalam' },
    { id = 'translateClipboardToEnglish', title = 'Translate clipboard to English' },
    { id = 'showLastTranslation', title = 'Show last translation' },
    { id = 'openTranslatorSettings', title = 'Open Translator menu' },
  },
}

-- ============================================================================
-- Configuration & State
-- ============================================================================

local MAX_CHUNK_BYTES = 1200
local MAX_DIALOG_BYTES = 19000
local MAX_CHILD_NODES = 60
local LONG_TEXT_CHARS = 700
local STORAGE_LAST_KEY = 'kts_tr_last_text_v2'
local STORAGE_LAST_LANG_KEY = 'kts_tr_last_lang_v2'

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
  engine = getSetting('engine', 'google_first'),
  copyToClipboard = getSetting('copyToClipboard', false) == true,
  autoSpeechLang = getSetting('autoSpeechLang', true) ~= false,
  showDialogLong = getSetting('showDialogLong', false) == true,
  enableReadingControl = getSetting('enableReadingControl', true) ~= false,
  soundFeedback = getSetting('soundFeedback', true) ~= false,
}

local function loadStored(key, fallback)
  if sf.storage and type(sf.storage.get) == 'function' then
    local ok, val = pcall(sf.storage.get, key, fallback)
    if ok and val ~= nil then
      return val
    end
  end
  return fallback
end

local state = {
  busy = false,
  lastText = loadStored(STORAGE_LAST_KEY, ''),
  lastLang = loadStored(STORAGE_LAST_LANG_KEY, 'ml'),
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

local function utf8Length(s)
  if type(s) ~= 'string' or s == '' then return 0 end
  if utf8 and type(utf8.len) == 'function' then
    local ok, n = pcall(utf8.len, s)
    if ok and type(n) == 'number' then
      return n
    end
  end
  return #s
end

local function utf8SafeTruncate(s, maxBytes)
  if type(s) ~= 'string' or #s <= maxBytes then
    return s or ''
  end
  local out = {}
  local bytes = 0
  local pattern = (utf8 and utf8.charpattern) or '[%z\1-\127\194-\244][\128-\191]*'
  for ch in s:gmatch(pattern) do
    if bytes + #ch > maxBytes then
      break
    end
    out[#out + 1] = ch
    bytes = bytes + #ch
  end
  return table.concat(out)
end

local function playCue(name)
  if cfg.soundFeedback and type(sf.playSound) == 'function' then
    pcall(sf.playSound, name)
  end
end

local function speakText(text, lang)
  if not text or text == '' then return end
  local opts = { interrupt = true }
  if cfg.autoSpeechLang and lang and lang ~= '' then
    opts.language = lang
  end
  pcall(sf.speak, text, opts)
end

local function urlEncode(str)
  return (str:gsub('([^%w%-_%.~])', function(c)
    return string.format('%%%02X', string.byte(c))
  end))
end

-- Check if Malayalam Unicode characters (U+0D00 to U+0D7F) are dominant in text
local function isMalayalamDominant(text)
  if type(text) ~= 'string' or text == '' then return false end
  local mlCount = 0
  local latinCount = 0

  local ok = pcall(function()
    for _, cp in utf8.codes(text) do
      if cp >= 0x0D00 and cp <= 0x0D7F then
        mlCount = mlCount + 1
      elseif (cp >= 0x41 and cp <= 0x5A) or (cp >= 0x61 and cp <= 0x7A) then
        latinCount = latinCount + 1
      end
    end
  end)

  if not ok then
    for _ in text:gmatch('\224[\180\181][\128-\191]') do
      mlCount = mlCount + 1
    end
    for _ in text:gmatch('[A-Za-z]') do
      latinCount = latinCount + 1
    end
  end

  return mlCount >= 2 and mlCount >= latinCount
end

-- Split long text into UTF-8 safe chunks under MAX_CHUNK_BYTES
local function splitTextIntoChunks(text, maxBytes)
  if #text <= maxBytes then
    return { text }
  end

  local chunks = {}
  local current = ''
  local pattern = (utf8 and utf8.charpattern) or '[%z\1-\127\194-\244][\128-\191]*'

  local function flush()
    if trim(current) ~= '' then
      chunks[#chunks + 1] = trim(current)
    end
    current = ''
  end

  local function pushPiece(piece, sep)
    if piece == '' then return end
    if #piece > maxBytes then
      local sub = ''
      for ch in piece:gmatch(pattern) do
        if #sub + #ch > maxBytes then
          if current ~= '' then flush() end
          chunks[#chunks + 1] = sub
          sub = ch
        else
          sub = sub .. ch
        end
      end
      if sub ~= '' then
        if #current + #sep + #sub > maxBytes then
          flush()
          current = sub
        else
          current = current == '' and sub or (current .. sep .. sub)
        end
      end
      return
    end

    if current == '' then
      current = piece
    elseif #current + #sep + #piece <= maxBytes then
      current = current .. sep .. piece
    else
      flush()
      current = piece
    end
  end

  for line in (text .. '\n'):gmatch('(.-)\n') do
    local cleanLine = trim(line)
    if cleanLine ~= '' then
      if #cleanLine <= maxBytes then
        pushPiece(cleanLine, '\n')
      else
        for word in cleanLine:gmatch('%S+') do
          pushPiece(word, ' ')
        end
      end
    end
  end

  flush()
  return chunks
end

-- ============================================================================
-- Text Extraction from Focused Element
-- ============================================================================

local function collectChildText(node, depth, budget)
  if not node or depth <= 0 or budget.count >= MAX_CHILD_NODES then
    return ''
  end
  local okC, children = pcall(function() return node:children() end)
  if not okC or type(children) ~= 'table' or #children == 0 then
    return ''
  end

  local parts = {}
  local seen = {}

  for _, child in ipairs(children) do
    if budget.count >= MAX_CHILD_NODES then break end
    budget.count = budget.count + 1
    if child and child.visible ~= false then
      local t = cleanText(child.text or '')
      if t == '' then
        t = cleanText(child.contentDescription or '')
      end
      if t == '' and (child.childCount or 0) > 0 then
        t = collectChildText(child, depth - 1, budget)
      end
      if t ~= '' then
        local key = t:lower()
        if not seen[key] then
          seen[key] = true
          parts[#parts + 1] = t
        end
      end
    end
  end

  return table.concat(parts, ', ')
end

local function extractFocusedText(eventNode)
  local node = eventNode
  if not node then
    local okF, foc = pcall(sf.screen.focused)
    if okF then node = foc end
  end

  if node then
    local t = cleanText(node.text or '')
    if t ~= '' then return t end

    local d = cleanText(node.contentDescription or '')
    if d ~= '' then return d end

    if (node.childCount or 0) > 0 then
      local childTxt = collectChildText(node, 5, { count = 0 })
      if childTxt ~= '' then return childTxt end
    end
  end

  local okLast, lastSaid = pcall(sf.speech.last)
  if okLast and type(lastSaid) == 'string' then
    local cleaned = cleanText(lastSaid)
    if cleaned ~= '' then return cleaned end
  end

  return ''
end

-- ============================================================================
-- Translation Engines (Google Translate + SandFly Built-in)
-- ============================================================================

local function translateChunkViaGoogle(chunk, targetLang, sourceLang)
  local sl = (sourceLang and sourceLang ~= '') and sourceLang or 'auto'
  local url = 'https://translate.googleapis.com/translate_a/single?client=gtx&sl='
    .. urlEncode(sl)
    .. '&tl=' .. urlEncode(targetLang)
    .. '&dt=t&q=' .. urlEncode(chunk)

  local okFetch, res = pcall(sf.fetch, url, {
    method = 'GET',
    timeout = 15000,
    headers = {
      ['User-Agent'] = 'Mozilla/5.0',
    },
  })

  if not okFetch or not res or not res.ok then
    return nil, okFetch and ('HTTP ' .. tostring(res and res.status or 'error')) or tostring(res)
  end

  local okJson, data = pcall(function() return res:json() end)
  if not okJson or type(data) ~= 'table' or type(data[1]) ~= 'table' then
    return nil, 'Invalid translation response'
  end

  local segments = {}
  for _, seg in ipairs(data[1]) do
    if type(seg) == 'table' and type(seg[1]) == 'string' then
      segments[#segments + 1] = seg[1]
    end
  end

  local result = cleanText(table.concat(segments, ''))
  if result == '' then
    return nil, 'Empty translation'
  end
  return result, nil
end

local function translateChunkViaSandFly(chunk, targetLang, sourceLang)
  if type(sf.translate) ~= 'function' then
    return nil, 'Built-in translate unavailable'
  end

  local opts = { to = targetLang }
  if sourceLang and sourceLang ~= '' and sourceLang ~= 'auto' then
    opts.from = sourceLang
  end

  local ok, res = pcall(sf.translate, chunk, opts)
  if ok and type(res) == 'table' and type(res.text) == 'string' then
    local result = cleanText(res.text)
    if result ~= '' then
      return result, nil
    end
  end

  return nil, ok and 'Empty built-in result' or tostring(res)
end

local function translateChunk(chunk, targetLang, sourceLang)
  if cfg.engine == 'sandfly_only' then
    return translateChunkViaSandFly(chunk, targetLang, sourceLang)
  elseif cfg.engine == 'sandfly_first' then
    local out, err = translateChunkViaSandFly(chunk, targetLang, sourceLang)
    if out then return out, nil end
    sf.log.warn('SandFly built-in failed, falling back to Google: ' .. tostring(err))
    return translateChunkViaGoogle(chunk, targetLang, sourceLang)
  else
    local out, err = translateChunkViaGoogle(chunk, targetLang, sourceLang)
    if out then return out, nil end
    sf.log.warn('Google Translate failed, falling back to SandFly: ' .. tostring(err))
    return translateChunkViaSandFly(chunk, targetLang, sourceLang)
  end
end

local function translateFullText(text, targetLang, sourceLang)
  local chunks = splitTextIntoChunks(text, MAX_CHUNK_BYTES)
  local translatedParts = {}

  for _, chunk in ipairs(chunks) do
    local out, err = translateChunk(chunk, targetLang, sourceLang)
    if not out then
      return nil, err
    end
    translatedParts[#translatedParts + 1] = out
  end

  return cleanText(table.concat(translatedParts, '\n')), nil
end

-- ============================================================================
-- Core Translation Actions
-- ============================================================================

local function saveLastTranslation(text, lang)
  state.lastText = text
  state.lastLang = lang
  if sf.storage and type(sf.storage.set) == 'function' then
    if #text <= 100000 then
      pcall(sf.storage.set, STORAGE_LAST_KEY, text)
      pcall(sf.storage.set, STORAGE_LAST_LANG_KEY, lang)
    end
  end
end

local function performTranslation(sourceText, targetLang, sourceLang)
  if state.busy then
    playCue('beep')
    speakText('Translation in progress', 'en')
    return
  end

  local text = cleanText(sourceText)
  if text == '' then
    playCue('beep')
    speakText('No text found to translate', 'en')
    return
  end

  state.busy = true
  playCue('click')

  local translated, err = translateFullText(text, targetLang, sourceLang)
  state.busy = false

  if not translated or translated == '' then
    playCue('beep')
    sf.log.error('Translation failed: ' .. tostring(err))
    speakText('Translation failed. Check internet connection', 'en')
    return
  end

  saveLastTranslation(translated, targetLang)

  if cfg.copyToClipboard then
    pcall(sf.clipboard.set, translated)
  end

  if cfg.showDialogLong and utf8Length(translated) >= LONG_TEXT_CHARS then
    local title = targetLang == 'ml' and 'Malayalam Translation' or 'English Translation'
    pcall(sf.ui.text, title, utf8SafeTruncate(translated, MAX_DIALOG_BYTES))
  else
    speakText(translated, targetLang)
  end
end

local function translateFocused(eventNode, targetLang)
  local text = extractFocusedText(eventNode)
  if text == '' then
    playCue('beep')
    speakText('No text on focused item', 'en')
    return
  end

  local resolvedTarget = targetLang
  local sourceLang = 'auto'

  if targetLang == 'smart' then
    if isMalayalamDominant(text) then
      resolvedTarget = 'en'
      sourceLang = 'ml'
    else
      resolvedTarget = 'ml'
      sourceLang = 'auto'
    end
  elseif targetLang == 'en' and isMalayalamDominant(text) then
    sourceLang = 'ml'
  end

  performTranslation(text, resolvedTarget, sourceLang)
end

local function translateClipboard(targetLang)
  local okClip, clip = pcall(sf.clipboard.get)
  local text = okClip and cleanText(clip or '') or ''
  if text == '' then
    playCue('beep')
    speakText('Clipboard is empty or unreadable', 'en')
    return
  end

  local sourceLang = (targetLang == 'en' and isMalayalamDominant(text)) and 'ml' or 'auto'
  performTranslation(text, targetLang, sourceLang)
end

local function copyLastTranslation()
  if state.lastText == '' then
    playCue('beep')
    speakText('No translation saved yet', 'en')
    return
  end
  local ok = pcall(sf.clipboard.set, state.lastText)
  if ok then
    playCue('end')
    speakText('Translation copied', 'en')
  else
    playCue('beep')
    speakText('Could not copy translation', 'en')
  end
end

local function showLastTranslation()
  if state.lastText == '' then
    playCue('beep')
    speakText('No translation saved yet', 'en')
    return
  end
  local title = state.lastLang == 'ml' and 'Last Translation (Malayalam)' or 'Last Translation (English)'
  pcall(sf.ui.text, title, utf8SafeTruncate(state.lastText, MAX_DIALOG_BYTES))
end

local function openTranslatorMenu(eventNode)
  local copyState = cfg.copyToClipboard and 'ON' or 'OFF'
  local langState = cfg.autoSpeechLang and 'ON' or 'OFF'

  local choices = {
    { value = 'to_ml', label = 'Translate focused to Malayalam' },
    { value = 'to_en', label = 'Translate focused to English' },
    { value = 'smart', label = 'Smart translate (Malayalam / English auto)' },
    { value = 'clip_ml', label = 'Translate clipboard to Malayalam' },
    { value = 'clip_en', label = 'Translate clipboard to English' },
  }

  if state.lastText ~= '' then
    choices[#choices + 1] = { value = 'show_last', label = 'Show last translation' }
    choices[#choices + 1] = { value = 'copy_last', label = 'Copy last translation' }
  end

  choices[#choices + 1] = { value = 'toggle_copy', label = 'Auto-copy to clipboard: ' .. copyState }
  choices[#choices + 1] = { value = 'toggle_lang', label = 'Auto TTS language switch: ' .. langState }

  local ok, choice = pcall(sf.ui.choose, 'Instant Translator', choices)
  if not ok or not choice then return end

  if choice == 'to_ml' then
    translateFocused(eventNode, 'ml')
  elseif choice == 'to_en' then
    translateFocused(eventNode, 'en')
  elseif choice == 'smart' then
    translateFocused(eventNode, 'smart')
  elseif choice == 'clip_ml' then
    translateClipboard('ml')
  elseif choice == 'clip_en' then
    translateClipboard('en')
  elseif choice == 'show_last' then
    showLastTranslation()
  elseif choice == 'copy_last' then
    copyLastTranslation()
  elseif choice == 'toggle_copy' then
    cfg.copyToClipboard = not cfg.copyToClipboard
    pcall(sf.settings.set, 'copyToClipboard', cfg.copyToClipboard)
    speakText('Auto copy ' .. (cfg.copyToClipboard and 'on' or 'off'), 'en')
  elseif choice == 'toggle_lang' then
    cfg.autoSpeechLang = not cfg.autoSpeechLang
    pcall(sf.settings.set, 'autoSpeechLang', cfg.autoSpeechLang)
    speakText('Auto language switch ' .. (cfg.autoSpeechLang and 'on' or 'off'), 'en')
  end
end

-- ============================================================================
-- Hooks, Reading Control & Commands
-- ============================================================================

sf.onSettingChange(function(key, value)
  if key == 'engine' then
    cfg.engine = value
  elseif key == 'copyToClipboard' or key == 'showDialogLong' then
    cfg[key] = value == true
  elseif key == 'autoSpeechLang' or key == 'enableReadingControl' or key == 'soundFeedback' then
    cfg[key] = value ~= false
  end
end)

sf.onReadingControl('kts_translate', function(item)
  if not cfg.enableReadingControl or not item then return nil end

  local actions = {
    { title = 'Translate to Malayalam', run = function(node) translateFocused(node, 'ml') end },
    { title = 'Translate to English', run = function(node) translateFocused(node, 'en') end },
    { title = 'Smart translate (ML / EN)', run = function(node) translateFocused(node, 'smart') end },
  }

  if state.lastText ~= '' then
    actions[#actions + 1] = { title = 'Copy last translation', run = copyLastTranslation }
    actions[#actions + 1] = { title = 'Show last translation', run = showLastTranslation }
  end

  actions[#actions + 1] = { title = 'Translator menu', run = function(node) openTranslatorMenu(node) end }
  return actions
end)

sf.onCommand('translateToMalayalam', function(e) translateFocused(e and e.node, 'ml') end)
sf.onCommand('translateToEnglish', function(e) translateFocused(e and e.node, 'en') end)
sf.onCommand('translateSmart', function(e) translateFocused(e and e.node, 'smart') end)
sf.onCommand('translateClipboardToMalayalam', function() translateClipboard('ml') end)
sf.onCommand('translateClipboardToEnglish', function() translateClipboard('en') end)
sf.onCommand('showLastTranslation', showLastTranslation)
sf.onCommand('openTranslatorSettings', function(e) openTranslatorMenu(e and e.node) end)
