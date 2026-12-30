local manifest = {
  id = 'kts.voice-typing',
  name = 'KTS Voice Typing',
  author = 'Shihabudheen K.T',
  version = '1.6',
  minApiVersion = 8,
  testedApiVersion = 8,
  description = 'Types what you say into any edit box on the screen, without opening the keyboard. Start it, speak, and the words appear in the field. It can keep listening in continuous live mode, add full stops and spaces, and translate what you say into another language before typing it.\n\nFeatures:\n- Voice typing into the focused edit box, with no keyboard\n- Continuous live mode for long dictation\n- Automatic full stop and space\n- Translate the dictation into a target language\n- A choice of recognition language, including Malayalam, English, Hindi and Arabic\n- Append to the text already in the field, or replace it\n- Speak the dictated text back',
  permissions = {
    'screen',
    'actions',
    'speech',
    'input',
    'dialogs',
    'clipboard',
    'network',
    'java',
  },
  settings = {
    {
      key = 'language',
      type = 'list',
      title = 'Voice typing language',
      default = 'ml-IN',
      options = {
        { value = 'ml-IN', label = 'Malayalam' },
        { value = 'en-IN', label = 'English' },
        { value = 'hi-IN', label = 'Hindi' },
        { value = 'ar-SA', label = 'Arabic' },
      },
    },
    {
      key = 'translateEnabled',
      type = 'switch',
      title = 'Translate dictated text',
      summary = 'Translate recognized speech into the target language before typing',
      default = false,
    },
    {
      key = 'translateTo',
      type = 'list',
      title = 'Translation target language',
      default = 'en',
      options = {
        { value = 'en', label = 'English' },
        { value = 'ml', label = 'Malayalam' },
        { value = 'hi', label = 'Hindi' },
        { value = 'ar', label = 'Arabic' },
      },
    },
    {
      key = 'continuousMode',
      type = 'switch',
      title = 'Continuous live mode',
      summary = 'Keep voice typing active until manually stopped, even during silence',
      default = true,
    },
    {
      key = 'autoPunctuation',
      type = 'switch',
      title = 'Auto full stop and space',
      summary = 'Add a full stop and space at the end of each recognized sentence',
      default = true,
    },
    {
      key = 'appendMode',
      type = 'switch',
      title = 'Append to existing text',
      summary = 'Add dictated text after existing text instead of replacing it',
      default = true,
    },
    {
      key = 'speakResult',
      type = 'switch',
      title = 'Speak dictated text',
      summary = 'Read recognized text aloud in single-shot mode',
      default = true,
    },
  },
  commands = {
    { id = 'toggle_voice_typing', title = 'Start or stop voice typing' },
    { id = 'toggle_translation', title = 'Toggle voice typing translation' },
    { id = 'next_target_language', title = 'Next translation target language' },
    { id = 'choose_target_language', title = 'Choose translation target language' },
    { id = 'toggle_continuous_mode', title = 'Toggle continuous live mode' },
    { id = 'next_language', title = 'Next voice typing language' },
    { id = 'choose_language', title = 'Choose voice typing language' },
  },
  readingControls = {
    { id = 'voice_typing', title = 'Voice typing' },
  },
}

local LANGUAGES = {
  { code = 'ml-IN', short = 'ml', name = 'Malayalam' },
  { code = 'en-IN', short = 'en', name = 'English' },
  { code = 'hi-IN', short = 'hi', name = 'Hindi' },
  { code = 'ar-SA', short = 'ar', name = 'Arabic' },
}

local TARGET_LANGUAGES = {
  { short = 'en', name = 'English' },
  { short = 'ml', name = 'Malayalam' },
  { short = 'hi', name = 'Hindi' },
  { short = 'ar', name = 'Arabic' },
}

local ERROR_MESSAGES = {
  [1] = 'Network timeout. Please check your internet connection.',
  [2] = 'Network error. Please check your internet connection.',
  [3] = 'Audio recording error.',
  [4] = 'Speech server error.',
  [5] = 'Speech client error.',
  [6] = 'No speech detected.',
  [7] = 'Could not recognize speech. Please try again.',
  [8] = 'Speech recognizer is busy.',
  [9] = 'Microphone permission is required for SandFly.',
  [11] = 'Speech service disconnected.',
  [12] = 'Selected language is not supported.',
  [13] = 'Selected language is unavailable.',
}

local COMMON_PLACEHOLDERS = {
  ['message'] = true,
  ['message...'] = true,
  ['type a message'] = true,
  ['write a message'] = true,
  ['send a message'] = true,
  ['text message'] = true,
  ['add a comment'] = true,
  ['add a comment...'] = true,
  ['write a comment'] = true,
  ['write a reply'] = true,
  ['reply'] = true,
  ['search'] = true,
  ['search...'] = true,
}

local isListening = false
local activeRecognizer = nil
local activeTargetNode = nil
local activeSessionId = 0
local safetyTimerId = nil
local restartTimerId = nil
local lastPartialText = nil

local function getLanguageByCode(code)
  for i, lang in ipairs(LANGUAGES) do
    if lang.code == code then
      return lang, i
    end
  end
  return LANGUAGES[1], 1
end

local function getTargetLanguageByShort(short)
  for i, lang in ipairs(TARGET_LANGUAGES) do
    if lang.short == short then
      return lang, i
    end
  end
  return TARGET_LANGUAGES[1], 1
end

local function getCurrentLanguage()
  local saved = sf.storage.get('language', nil)
  if not saved then
    local ok, val = pcall(sf.settings.get, 'language')
    if ok and val then
      saved = val
    end
  end
  return getLanguageByCode(saved or 'ml-IN')
end

local function setCurrentLanguage(code, announce)
  local lang = getLanguageByCode(code)
  sf.storage.set('language', lang.code)
  pcall(sf.settings.set, 'language', lang.code)
  if announce then
    sf.speak('Voice typing language set to ' .. lang.name, { interrupt = true })
  end
  return lang
end

local function getTargetLanguage()
  local saved = sf.storage.get('translateTo', nil)
  if not saved then
    local ok, val = pcall(sf.settings.get, 'translateTo')
    if ok and val then
      saved = val
    end
  end
  return getTargetLanguageByShort(saved or 'en')
end

local function getBoolSetting(key, defaultValue)
  local saved = sf.storage.get(key, nil)
  if saved ~= nil then
    return saved == true
  end
  local ok, val = pcall(sf.settings.get, key)
  if ok and val ~= nil then
    return val == true
  end
  return defaultValue
end

local function isTranslationEnabled()
  return getBoolSetting('translateEnabled', false)
end

local function setTranslationEnabled(enabled, announce)
  local state = enabled == true
  sf.storage.set('translateEnabled', state)
  pcall(sf.settings.set, 'translateEnabled', state)
  if announce then
    if state then
      local src = getCurrentLanguage()
      local target = getTargetLanguage()
      sf.speak('Translation on: ' .. src.name .. ' to ' .. target.name, { interrupt = true })
    else
      sf.speak('Translation off', { interrupt = true })
    end
  end
end

local function setTargetLanguage(short, announce, autoEnable)
  local lang = getTargetLanguageByShort(short)
  sf.storage.set('translateTo', lang.short)
  pcall(sf.settings.set, 'translateTo', lang.short)
  if autoEnable then
    sf.storage.set('translateEnabled', true)
    pcall(sf.settings.set, 'translateEnabled', true)
  end
  if announce then
    local src = getCurrentLanguage()
    if isTranslationEnabled() then
      sf.speak('Translation on: ' .. src.name .. ' to ' .. lang.name, { interrupt = true })
    else
      sf.speak('Translation target language set to ' .. lang.name, { interrupt = true })
    end
  end
  return lang
end

local function toggleTranslation()
  setTranslationEnabled(not isTranslationEnabled(), true)
end

local function isContinuousMode()
  return getBoolSetting('continuousMode', true)
end

local function setContinuousMode(enabled, announce)
  local state = enabled == true
  sf.storage.set('continuousMode', state)
  pcall(sf.settings.set, 'continuousMode', state)
  if announce then
    if state then
      sf.speak('Continuous live mode on', { interrupt = true })
    else
      sf.speak('Continuous live mode off. Voice typing will stop after each sentence.', { interrupt = true })
    end
  end
end

local function toggleContinuousMode()
  setContinuousMode(not isContinuousMode(), true)
end

local function getNextLanguage()
  local _, idx = getCurrentLanguage()
  local nextIdx = (idx % #LANGUAGES) + 1
  return LANGUAGES[nextIdx]
end

local function cycleLanguage()
  local nextLang = getNextLanguage()
  setCurrentLanguage(nextLang.code, true)
end

local function chooseLanguageDialog()
  local current = getCurrentLanguage()
  local choices = {}
  for _, lang in ipairs(LANGUAGES) do
    table.insert(choices, { value = lang.code, label = lang.name })
  end
  local picked = sf.ui.choose('Voice typing language', choices, { selected = current.code })
  if picked then
    setCurrentLanguage(picked, true)
  end
end

local function getNextTargetLanguage()
  local _, idx = getTargetLanguage()
  local nextIdx = (idx % #TARGET_LANGUAGES) + 1
  return TARGET_LANGUAGES[nextIdx]
end

local function cycleTargetLanguage()
  local nextLang = getNextTargetLanguage()
  setTargetLanguage(nextLang.short, true, true)
end

local function chooseTargetLanguageDialog()
  local current = getTargetLanguage()
  local choices = {}
  for _, lang in ipairs(TARGET_LANGUAGES) do
    table.insert(choices, { value = lang.short, label = lang.name })
  end
  local picked = sf.ui.choose('Translation target language', choices, { selected = current.short })
  if picked then
    setTargetLanguage(picked, true, true)
  end
end

local function urlEncode(str)
  return (str:gsub('([^%w%-_%.~])', function(c)
    return string.format('%%%02X', string.byte(c))
  end))
end

local function translateTextIfNeeded(text)
  if not isTranslationEnabled() then
    return text
  end
  local src = getCurrentLanguage().short
  local dst = getTargetLanguage().short
  if src == dst then
    return text
  end

  local permDenied = false

  -- 1. Try SandFly built-in translation first
  local okNative, result = pcall(sf.translate, text, { from = src, to = dst })
  if okNative and type(result) == 'table' and type(result.text) == 'string' and result.text ~= '' then
    return result.text
  elseif not okNative and type(result) == 'string' and result:find('network permission') then
    permDenied = true
  end

  if permDenied then
    sf.log.error('Translation skipped: network permission is disabled.')
    sf.speak('Network permission is required for translation.', { interrupt = false })
    return text
  end

  local headers = {
    ['User-Agent'] = 'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36',
  }

  -- 2. Fallback to Google Translate HTTPS endpoint
  local gUrl = 'https://translate.googleapis.com/translate_a/single?client=gtx&sl='
    .. src .. '&tl=' .. dst .. '&dt=t&q=' .. urlEncode(text)
  local okFetch, resp = pcall(sf.fetch, gUrl, { headers = headers, timeout = 10000 })
  if okFetch and resp and resp.ok then
    local okJson, data = pcall(function() return resp:json() end)
    if okJson and type(data) == 'table' and type(data[1]) == 'table' then
      local parts = {}
      for _, seg in ipairs(data[1]) do
        if type(seg) == 'table' and type(seg[1]) == 'string' then
          table.insert(parts, seg[1])
        end
      end
      local joined = table.concat(parts, '')
      if joined ~= '' then
        return joined
      end
    end
  elseif not okFetch then
    sf.log.warn('Google Translate fetch error: ' .. tostring(resp))
  end

  -- 3. Second fallback: MyMemory free translation API
  local mmUrl = 'https://api.mymemory.translated.net/get?q='
    .. urlEncode(text) .. '&langpair=' .. src .. '%7C' .. dst
  local okMM, respMM = pcall(sf.fetch, mmUrl, { headers = headers, timeout = 10000 })
  if okMM and respMM and respMM.ok then
    local okJson, data = pcall(function() return respMM:json() end)
    if okJson and type(data) == 'table' and type(data.responseData) == 'table' then
      local translated = data.responseData.translatedText
      if type(translated) == 'string' and translated ~= '' then
        return translated
      end
    end
  end

  sf.log.warn('All translation methods failed; inserting original recognized text.')
  return text
end

local function callStatic(cls, methodName, ...)
  local ok, res = pcall(cls[methodName], ...)
  if ok then
    return res
  end
  local ok2, res2 = pcall(cls[methodName], cls, ...)
  if ok2 then
    return res2
  end
  return nil
end

local function getAndroidContext()
  local ok, ActivityThread = pcall(java.import, 'android.app.ActivityThread')
  if not ok or not ActivityThread then
    return nil
  end
  return callStatic(ActivityThread, 'currentApplication')
end

local function postToMainThread(fn)
  local okH, Handler = pcall(java.import, 'android.os.Handler')
  local okL, Looper = pcall(java.import, 'android.os.Looper')
  if not okH or not okL or not Handler or not Looper then
    return false
  end
  local mainLooper = callStatic(Looper, 'getMainLooper')
  if not mainLooper then
    return false
  end
  local okNew, handler = pcall(java.new, Handler, mainLooper)
  if not okNew or not handler then
    return false
  end
  local okProxy, runnable = pcall(java.proxy, 'java.lang.Runnable', {
    run = function()
      pcall(fn)
    end,
  })
  if not okProxy or not runnable then
    return false
  end
  local okPost = pcall(function()
    handler:post(runnable)
  end)
  return okPost
end

local function clearTimers()
  if safetyTimerId then
    pcall(sf.clearTimer, safetyTimerId)
    safetyTimerId = nil
  end
  if restartTimerId then
    pcall(sf.clearTimer, restartTimerId)
    restartTimerId = nil
  end
end

local function destroyRecognizerOnMainThread(recognizer)
  if not recognizer then
    return
  end
  postToMainThread(function()
    pcall(function() recognizer:cancel() end)
    pcall(function() recognizer:destroy() end)
  end)
end

local function releaseCurrentRecognizer()
  local old = activeRecognizer
  activeRecognizer = nil
  lastPartialText = nil
  if old then
    destroyRecognizerOnMainThread(old)
  end
end

local function resetListeningState()
  clearTimers()
  releaseCurrentRecognizer()
  isListening = false
  activeTargetNode = nil
end

local function extractFirstResult(bundle, key)
  if bundle == nil then
    return nil
  end
  local okList, list = pcall(function()
    return bundle:getStringArrayList(key)
  end)
  if okList and list ~= nil then
    local okSize, size = pcall(function() return list:size() end)
    if okSize and size and size > 0 then
      local okGet, first = pcall(function() return list:get(0) end)
      if okGet and first ~= nil then
        local text = tostring(first)
        if text ~= '' then
          return text
        end
      end
    end
  end
  return nil
end

local function findTargetEditBox(preferredNode)
  if preferredNode and preferredNode.editable then
    return preferredNode
  end
  local okF, focused = pcall(sf.screen.focused)
  if okF and focused and focused.editable then
    return focused
  end
  local okI, inputFocused = pcall(sf.screen.inputFocused)
  if okI and inputFocused and inputFocused.editable then
    return inputFocused
  end
  local okV, visibleEdit = pcall(sf.screen.find, { editable = true, visible = true })
  if okV and visibleEdit then
    return visibleEdit
  end
  local okA, anyEdit = pcall(sf.screen.find, { editable = true })
  if okA and anyEdit then
    return anyEdit
  end
  return nil
end

local function getRealExistingText(node)
  if not node then
    return ''
  end
  if node.showingHintText == true or node.showingHint == true then
    return ''
  end
  local existing = node.text or ''
  local trimmed = existing:match('^%s*(.-)%s*$') or ''
  if trimmed == '' then
    return ''
  end
  local hint = node.hint or ''
  local trimmedHint = hint:match('^%s*(.-)%s*$') or ''
  if trimmedHint ~= '' and trimmed:lower() == trimmedHint:lower() then
    return ''
  end
  if COMMON_PLACEHOLDERS[trimmed:lower()] then
    return ''
  end
  return existing
end

local function formatSentence(text)
  local trimmed = text:match('^%s*(.-)%s*$') or text
  if trimmed == '' then
    return ''
  end
  local autoPunct = getBoolSetting('autoPunctuation', true)
  if not autoPunct then
    return trimmed
  end
  local hasEndingPunct = trimmed:match('[%.%!%?]$') ~= nil
    or trimmed:sub(-3) == '\224\165\164' -- Hindi danda
    or trimmed:sub(-2) == '\216\159'    -- Arabic question mark
  if hasEndingPunct then
    return trimmed .. ' '
  end
  return trimmed .. '. '
end

local function insertRecognizedText(recognizedText, keepSessionAlive)
  if not recognizedText or recognizedText == '' then
    if not keepSessionAlive then
      sf.speak('No speech recognized.', { interrupt = true })
    end
    return
  end

  local processedText = translateTextIfNeeded(recognizedText)
  local formatted = formatSentence(processedText)
  if formatted == '' then
    return
  end

  local node = nil
  if activeTargetNode then
    local okRef, refreshed = pcall(function() return activeTargetNode:refresh() end)
    if okRef and refreshed and refreshed.editable then
      node = refreshed
    end
  end
  if not node then
    node = findTargetEditBox(nil)
  end

  if keepSessionAlive then
    activeTargetNode = node
  else
    activeTargetNode = nil
  end

  if not node then
    pcall(sf.clipboard.set, formatted)
    if not keepSessionAlive then
      sf.speak('Edit box not found. Copied to clipboard: ' .. formatted, { interrupt = true })
    end
    return
  end

  local appendMode = getBoolSetting('appendMode', true)
  local existing = getRealExistingText(node)

  local finalText = formatted
  if appendMode and existing ~= '' then
    if existing:match('%s$') then
      finalText = existing .. formatted
    else
      finalText = existing .. ' ' .. formatted
    end
  end

  local okApply, applied = pcall(function()
    return node:setText(finalText)
  end)

  if okApply and applied then
    pcall(function()
      local charLen = utf8.len(finalText)
      if charLen then
        node:setSelection(charLen)
      end
    end)
    if keepSessionAlive then
      pcall(sf.playSound, 'click')
    else
      local speakResult = getBoolSetting('speakResult', true)
      if speakResult then
        sf.speak(formatted, { interrupt = true })
      else
        pcall(sf.playSound, 'click')
      end
    end
    return
  end

  local chunkToType = formatted
  if appendMode and existing ~= '' and not existing:match('%s$') then
    chunkToType = ' ' .. formatted
  end
  local okType, typed = pcall(sf.keys.type, chunkToType)
  if okType and typed then
    if keepSessionAlive then
      pcall(sf.playSound, 'click')
    else
      sf.speak(formatted, { interrupt = true })
    end
    return
  end

  pcall(sf.clipboard.set, formatted)
  if not keepSessionAlive then
    sf.speak('Could not insert text. Copied to clipboard: ' .. formatted, { interrupt = true })
  end
end

local launchRecognizerCycle

local function scheduleRestart(sessionId, delayMs)
  if sessionId ~= activeSessionId or not isListening then
    return
  end
  clearTimers()
  restartTimerId = sf.setTimeout(function()
    restartTimerId = nil
    if sessionId == activeSessionId and isListening then
      launchRecognizerCycle(sessionId, false)
    end
  end, delayMs or 350)
end

launchRecognizerCycle = function(sessionId, isFirstStart)
  if sessionId ~= activeSessionId or not isListening then
    return
  end

  local context = getAndroidContext()
  if not context then
    resetListeningState()
    sf.speak('Unable to access Android speech service.', { interrupt = true })
    return
  end

  local okSR, SpeechRecognizer = pcall(java.import, 'android.speech.SpeechRecognizer')
  local okRI, RecognizerIntent = pcall(java.import, 'android.speech.RecognizerIntent')
  local okIntent, Intent = pcall(java.import, 'android.content.Intent')
  if not okSR or not okRI or not okIntent then
    resetListeningState()
    sf.speak('Speech recognition API is unavailable.', { interrupt = true })
    return
  end

  local lang = getCurrentLanguage()
  local continuous = isContinuousMode()
  lastPartialText = nil

  clearTimers()
  if not continuous then
    safetyTimerId = sf.setTimeout(function()
      if isListening and sessionId == activeSessionId then
        local fallback = lastPartialText
        resetListeningState()
        if fallback and fallback ~= '' then
          insertRecognizedText(fallback, false)
        else
          sf.speak('Voice typing timed out.', { interrupt = true })
        end
      end
    end, 25000)
  end

  local posted = postToMainThread(function()
    if sessionId ~= activeSessionId or not isListening then
      return
    end

    if activeRecognizer then
      pcall(function() activeRecognizer:cancel() end)
      pcall(function() activeRecognizer:destroy() end)
      activeRecognizer = nil
    end

    local recognizer = callStatic(SpeechRecognizer, 'createSpeechRecognizer', context)
    if not recognizer then
      resetListeningState()
      sf.run(function()
        sf.speak('Could not start speech recognizer.', { interrupt = true })
      end)
      return
    end

    activeRecognizer = recognizer

    local listener = java.proxy('android.speech.RecognitionListener', {
      onReadyForSpeech = function() end,
      onBeginningOfSpeech = function() end,
      onRmsChanged = function() end,
      onBufferReceived = function() end,
      onEndOfSpeech = function()
        if sessionId ~= activeSessionId then return end
        if not isContinuousMode() then
          pcall(sf.playTone, 660, 60, { volume = 0.25 })
        end
      end,
      onError = function(a, b)
        if sessionId ~= activeSessionId or not isListening then return end
        local code = type(b) == 'number' and b or (type(a) == 'number' and a or -1)
        local fallback = lastPartialText
        local keepLive = isContinuousMode()

        if keepLive then
          if code == 6 or code == 7 or code == 8 or code == 5 then
            releaseCurrentRecognizer()
            sf.run(function()
              if fallback and fallback ~= '' then
                insertRecognizedText(fallback, true)
              end
              scheduleRestart(sessionId, code == 8 and 600 or 300)
            end)
            return
          end
        end

        resetListeningState()
        if (code == 7 or code == 6) and fallback and fallback ~= '' then
          sf.run(function()
            insertRecognizedText(fallback, false)
          end)
          return
        end
        local msg = ERROR_MESSAGES[code] or ('Speech recognition error ' .. tostring(code))
        sf.run(function()
          sf.speak(msg, { interrupt = true })
        end)
      end,
      onResults = function(a, b)
        if sessionId ~= activeSessionId or not isListening then return end
        local bundle = b ~= nil and b or a
        local recognizedText = extractFirstResult(bundle, SpeechRecognizer.RESULTS_RECOGNITION) or lastPartialText
        local keepLive = isContinuousMode()

        if keepLive then
          releaseCurrentRecognizer()
          sf.run(function()
            if recognizedText and recognizedText ~= '' then
              insertRecognizedText(recognizedText, true)
            end
            scheduleRestart(sessionId, 300)
          end)
        else
          resetListeningState()
          sf.run(function()
            insertRecognizedText(recognizedText, false)
          end)
        end
      end,
      onPartialResults = function(a, b)
        if sessionId ~= activeSessionId then return end
        local bundle = b ~= nil and b or a
        local partial = extractFirstResult(bundle, SpeechRecognizer.RESULTS_RECOGNITION)
        if partial and partial ~= '' then
          lastPartialText = partial
        end
      end,
      onEvent = function() end,
    })

    local intent = java.new(Intent, RecognizerIntent.ACTION_RECOGNIZE_SPEECH)
    intent:putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
    intent:putExtra(RecognizerIntent.EXTRA_LANGUAGE, lang.code)
    intent:putExtra(RecognizerIntent.EXTRA_LANGUAGE_PREFERENCE, lang.code)
    intent:putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true)
    intent:putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 1)
    pcall(function()
      intent:putExtra(RecognizerIntent.EXTRA_SPEECH_INPUT_MINIMUM_LENGTH_MILLIS, 3000)
      intent:putExtra(RecognizerIntent.EXTRA_SPEECH_INPUT_COMPLETE_SILENCE_LENGTH_MILLIS, 2000)
      intent:putExtra(RecognizerIntent.EXTRA_SPEECH_INPUT_POSSIBLY_COMPLETE_SILENCE_LENGTH_MILLIS, 1500)
      intent:putExtra(RecognizerIntent.EXTRA_CALLING_PACKAGE, context:getPackageName())
    end)

    recognizer:setRecognitionListener(listener)
    recognizer:startListening(intent)
  end)

  if not posted then
    resetListeningState()
    sf.speak('Failed to launch speech recognition.', { interrupt = true })
  end
end

local function stopVoiceTyping(announce)
  activeSessionId = activeSessionId + 1
  local fallback = lastPartialText
  clearTimers()
  releaseCurrentRecognizer()
  isListening = false
  if fallback and fallback ~= '' then
    insertRecognizedText(fallback, false)
  else
    activeTargetNode = nil
  end
  if announce then
    sf.playTone(520, 80, { volume = 0.35 })
    sf.speak('Voice typing stopped', { interrupt = true })
  end
end

local function startVoiceTyping(preferredNode)
  if isListening then
    stopVoiceTyping(true)
    return
  end

  local target = findTargetEditBox(preferredNode)
  if not target then
    sf.speak('No edit box found on this screen.', { interrupt = true })
    return
  end

  local context = getAndroidContext()
  if not context then
    sf.speak('Unable to access Android speech service.', { interrupt = true })
    return
  end

  local okSR, SpeechRecognizer = pcall(java.import, 'android.speech.SpeechRecognizer')
  if not okSR or not SpeechRecognizer then
    sf.speak('Speech recognition API is unavailable.', { interrupt = true })
    return
  end

  local available = callStatic(SpeechRecognizer, 'isRecognitionAvailable', context)
  if available == false then
    sf.speak('Google speech recognition is not available on this device.', { interrupt = true })
    return
  end

  activeTargetNode = target
  activeSessionId = activeSessionId + 1
  local sessionId = activeSessionId
  isListening = true
  lastPartialText = nil

  -- Stop TTS and play cue BEFORE opening the microphone
  pcall(sf.speech.stop)
  pcall(sf.playTone, 1046, 70, { volume = 0.35 })
  pcall(sf.vibrate, 40)
  sf.sleep(180)

  launchRecognizerCycle(sessionId, true)
end

sf.onSettingChange(function(key, value)
  if key == 'language' and value then
    local lang = getLanguageByCode(value)
    sf.storage.set('language', lang.code)
  elseif key == 'translateEnabled' and value ~= nil then
    sf.storage.set('translateEnabled', value == true)
  elseif key == 'translateTo' and value then
    local target = getTargetLanguageByShort(value)
    sf.storage.set('translateTo', target.short)
  elseif key == 'continuousMode' and value ~= nil then
    sf.storage.set('continuousMode', value == true)
  elseif key == 'autoPunctuation' and value ~= nil then
    sf.storage.set('autoPunctuation', value == true)
  end
end)

sf.onCommand('toggle_voice_typing', function(event)
  startVoiceTyping(event and event.node or nil)
end)

sf.onCommand('toggle_translation', function()
  toggleTranslation()
end)

sf.onCommand('next_target_language', function()
  cycleTargetLanguage()
end)

sf.onCommand('choose_target_language', function()
  chooseTargetLanguageDialog()
end)

sf.onCommand('toggle_continuous_mode', function()
  toggleContinuousMode()
end)

sf.onCommand('next_language', function()
  cycleLanguage()
end)

sf.onCommand('choose_language', function()
  chooseLanguageDialog()
end)

sf.onReadingControl('voice_typing', function()
  local current = getCurrentLanguage()
  local nextLang = getNextLanguage()
  local target = getTargetLanguage()
  local nextTarget = getNextTargetLanguage()
  local translateOn = isTranslationEnabled()
  local continuous = isContinuousMode()

  local startLabel
  if isListening then
    startLabel = 'Stop voice typing'
  elseif translateOn and current.short ~= target.short then
    startLabel = 'Start voice typing (' .. current.name .. ' to ' .. target.name .. ')'
  else
    startLabel = 'Start voice typing (' .. current.name .. ')'
  end

  local actions = {
    {
      title = startLabel,
      run = function(item)
        startVoiceTyping(item)
      end,
    },
    {
      title = translateOn and ('Translation: On (to ' .. target.name .. ')') or 'Translation: Off',
      run = function()
        toggleTranslation()
      end,
    },
    {
      title = 'Next target language (' .. nextTarget.name .. ')',
      run = function()
        cycleTargetLanguage()
      end,
    },
    {
      title = 'Choose target language',
      run = function()
        chooseTargetLanguageDialog()
      end,
    },
    {
      title = continuous and 'Continuous live mode: On (switch to single)' or 'Continuous live mode: Off (switch to live)',
      run = function()
        toggleContinuousMode()
      end,
    },
    {
      title = 'Next input language (' .. nextLang.name .. ')',
      run = function()
        cycleLanguage()
      end,
    },
  }

  for _, lang in ipairs(LANGUAGES) do
    local label = lang.code == current.code and ('Input: ' .. lang.name .. ' (current)') or ('Set input: ' .. lang.name)
    local targetCode = lang.code
    table.insert(actions, {
      title = label,
      run = function()
        setCurrentLanguage(targetCode, true)
      end,
    })
  end

  return actions
end)
