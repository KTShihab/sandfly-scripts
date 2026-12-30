local manifest = {
  id = 'kts-voice-recorder',
  name = 'KTS Voice Recorder',
  version = '1.3',
  author = 'Shihabudheen K.T',
  minApiVersion = 8,
  testedApiVersion = 8,
  keepLoaded = true,
  description = 'Records sound in the background as an M4A file, without opening a screen or the keyboard. It vibrates to say when it starts, pauses and stops, and the vibration works even with SandFly vibration off, so a class, a meeting or a tutorial can be recorded without a sound. When it stops, a window offers to play, rename or share the recording.\n\nFeatures:\n- Start, pause, resume and stop silently, from a gesture or the Actions menu\n- Vibration cues that work with SandFly vibration off\n- Live screen reader capture, so a tutorial is recorded as it is read\n- Play, rename or share the last recording\n- Settings for bitrate, channels, sample rate and audio source\n- A reading control for the recorder',
  permissions = { 'speech', 'input', 'dialogs', 'files', 'java' },
  settings = {
    {
      key = 'bitrate',
      type = 'list',
      title = 'Audio bitrate',
      default = '120',
      options = {
        { value = '64', label = '64 kbps (Compact)' },
        { value = '96', label = '96 kbps (Standard)' },
        { value = '120', label = '120 kbps (High)' },
        { value = '128', label = '128 kbps (Very High)' },
        { value = '192', label = '192 kbps (Studio)' },
      },
    },
    {
      key = 'channels',
      type = 'list',
      title = 'Audio channels',
      default = '1',
      options = {
        { value = '1', label = 'Mono (1 channel)' },
        { value = '2', label = 'Stereo (2 channels)' },
      },
    },
    {
      key = 'sampleRate',
      type = 'list',
      title = 'Sample rate',
      default = '44100',
      options = {
        { value = '44100', label = '44.1 kHz (Standard)' },
        { value = '48000', label = '48 kHz (High)' },
      },
    },
    {
      key = 'audioSource',
      type = 'list',
      title = 'Audio source',
      default = '1',
      options = {
        { value = '1', label = 'Microphone (Default)' },
        { value = '5', label = 'Camcorder (Wide / Loud speaker capture)' },
        { value = '0', label = 'System Default' },
      },
    },
    { key = 'openWindowOnStop', type = 'switch', title = 'Open recorder window automatically on Stop', default = true },
    { key = 'enableReadingControl', type = 'switch', title = 'Show KTS Voice Recorder in Reading controls', default = true },
  },
  readingControls = {
    { id = 'kts_voice_recorder', title = 'KTS Voice Recorder' },
  },
  commands = {
    { id = 'recOpenWindow', title = 'Open KTS Voice Recorder' },
    { id = 'recStartStop', title = 'Start / Stop recording (Silent)' },
    { id = 'recPauseResume', title = 'Pause / Resume recording (Silent)' },
    { id = 'recStart', title = 'Start recording (Silent)' },
    { id = 'recPause', title = 'Pause recording (Silent)' },
    { id = 'recResume', title = 'Resume recording (Silent)' },
    { id = 'recStop', title = 'Stop recording (Silent)' },
    { id = 'recPlayLast', title = 'Play / Stop last recording' },
    { id = 'recRenameLast', title = 'Rename last recording' },
    { id = 'recShareLast', title = 'Share last recording' },
  },
}

-- ============================================================================
-- Configuration & State
-- ============================================================================

local FOLDER_NAME = 'KTS Voice Recorder'
local STORAGE_LAST_PATH = 'kts_vr_last_path_v1'
local STORAGE_LAST_NAME = 'kts_vr_last_name_v1'

-- Distinct vibration cues (ms): number for single pulse, table { on, off, on, ... } for pattern
local VIBE_START = 120
local VIBE_PAUSE = { 65, 75, 65 }
local VIBE_RESUME = { 55, 65, 130 }
local VIBE_STOP = 250
local VIBE_ERROR = { 45, 45, 45, 45, 45 }

local function getSetting(key, fallback)
  if sf.settings and type(sf.settings.get) == 'function' then
    local ok, val = pcall(sf.settings.get, key)
    if ok and val ~= nil then
      return tostring(val)
    end
  end
  return fallback
end

local function getBoolSetting(key, fallback)
  if sf.settings and type(sf.settings.get) == 'function' then
    local ok, val = pcall(sf.settings.get, key)
    if ok and val ~= nil then
      return val == true
    end
  end
  return fallback
end

local cfg = {
  bitrate = tonumber(getSetting('bitrate', '120')) or 120,
  channels = tonumber(getSetting('channels', '1')) or 1,
  sampleRate = tonumber(getSetting('sampleRate', '44100')) or 44100,
  audioSource = tonumber(getSetting('audioSource', '1')) or 1,
  openWindowOnStop = getBoolSetting('openWindowOnStop', true),
  enableReadingControl = getBoolSetting('enableReadingControl', true),
}

local function loadStored(key, fallback)
  if sf.storage and type(sf.storage.get) == 'function' then
    local ok, val = pcall(sf.storage.get, key, fallback)
    if ok and type(val) == 'string' then
      return val
    end
  end
  return fallback
end

local state = {
  status = 'idle', -- 'idle' | 'recording' | 'paused'
  recorder = nil,
  currentPath = nil,
  currentName = nil,
  player = nil,
  playingPath = nil,
  window = nil,
  lastPath = loadStored(STORAGE_LAST_PATH, ''),
  lastName = loadStored(STORAGE_LAST_NAME, ''),
}

-- ============================================================================
-- Java Class Cache, Safe Static Caller & Android Context Helpers
-- ============================================================================

local J = {}
local cachedContext = nil

local function jImport(name)
  if J[name] == false then return nil end
  if not J[name] then
    local ok, cls = pcall(java.import, name)
    if ok and cls then
      J[name] = cls
    else
      J[name] = false
      return nil
    end
  end
  return J[name]
end

-- Calls a Java static method safely regardless of LuaJava colon vs dot convention
local function jStatic(cls, methodName, ...)
  if not cls then return false, 'nil class' end
  local args = table.pack(...)
  local ok1, res1 = pcall(function()
    return cls[methodName](cls, table.unpack(args, 1, args.n))
  end)
  if ok1 then return true, res1 end

  local ok2, res2 = pcall(function()
    return cls[methodName](table.unpack(args, 1, args.n))
  end)
  if ok2 then return true, res2 end

  return false, tostring(res1)
end

local function getAppContext()
  if cachedContext then return cachedContext end

  -- 1. ActivityThread.currentApplication()
  local ActivityThread = jImport('android.app.ActivityThread')
  if ActivityThread then
    local ok, app = jStatic(ActivityThread, 'currentApplication')
    if ok and app then
      cachedContext = app
      return app
    end
    local okAT, at = jStatic(ActivityThread, 'currentActivityThread')
    if okAT and at then
      local okApp, app2 = pcall(function() return at:getApplication() end)
      if okApp and app2 then
        cachedContext = app2
        return app2
      end
    end
  end

  -- 2. AppGlobals.getInitialApplication()
  local AppGlobals = jImport('android.app.AppGlobals')
  if AppGlobals then
    local ok, app = jStatic(AppGlobals, 'getInitialApplication')
    if ok and app then
      cachedContext = app
      return app
    end
  end

  -- 3. AccessibilityService singleton fallbacks
  local svcNames = {
    'com.google.android.accessibility.talkback.TalkBackService',
    'com.google.android.marvin.talkback.TalkBackService',
    'io.github.aaron_gh.sandfly.TalkBackService',
  }
  for _, svcName in ipairs(svcNames) do
    local svcCls = jImport(svcName)
    if svcCls then
      local ok, inst = jStatic(svcCls, 'getInstance')
      if ok and inst then
        local okApp, appCtx = pcall(function() return inst:getApplicationContext() end)
        cachedContext = (okApp and appCtx) or inst
        return cachedContext
      end
    end
  end

  -- 4. WindowManagerGlobal active views fallback
  local WMG = jImport('android.view.WindowManagerGlobal')
  if WMG then
    local okW, wm = jStatic(WMG, 'getInstance')
    if okW and wm then
      local okV, views = pcall(function() return wm.mViews end)
      if okV and views then
        local okSz, sz = pcall(function() return views:size() end)
        if okSz and type(sz) == 'number' and sz > 0 then
          local okCtx, vctx = pcall(function()
            local v = views:get(sz - 1)
            local c = v:getContext()
            return c:getApplicationContext() or c
          end)
          if okCtx and vctx then
            cachedContext = vctx
            return vctx
          end
        end
      end
    end
  end

  return nil
end

-- ============================================================================
-- Native Android Vibration Engine (Bypasses SandFly Vibration Feedback Setting)
-- ============================================================================

local function getNativeVibrator(ctx)
  if not ctx then return nil end
  local okVM, vm = pcall(function() return ctx:getSystemService('vibrator_manager') end)
  if okVM and vm then
    local okDef, vib = pcall(function() return vm:getDefaultVibrator() end)
    if okDef and vib then return vib end
  end
  local okV, vib = pcall(function() return ctx:getSystemService('vibrator') end)
  if okV and vib then return vib end
  return nil
end

local function vibrateCue(pattern)
  local ctx = getAppContext()
  local vib = getNativeVibrator(ctx)
  if vib then
    local VibrationEffect = jImport('android.os.VibrationEffect')
    local effect = nil

    if VibrationEffect then
      if type(pattern) == 'number' then
        local okE, eff = jStatic(VibrationEffect, 'createOneShot', math.floor(pattern), -1)
        if okE and eff then effect = eff end
      elseif type(pattern) == 'table' and #pattern > 0 then
        local Array = jImport('java.lang.reflect.Array')
        local LongCls = jImport('java.lang.Long')
        if Array and LongCls then
          -- Android createWaveform starts with an initial delay (0 ms), followed by { on, off, on, ... }
          local okArr, arr = jStatic(Array, 'newInstance', LongCls.TYPE, #pattern + 1)
          if okArr and arr then
            jStatic(Array, 'setLong', arr, 0, 0)
            for i = 1, #pattern do
              jStatic(Array, 'setLong', arr, i, math.floor(pattern[i]))
            end
            local okE, eff = jStatic(VibrationEffect, 'createWaveform', arr, -1)
            if okE and eff then effect = eff end
          end
        end
      end
    end

    if effect then
      -- Android 13-16: pass USAGE_ACCESSIBILITY so background vibrations are never suppressed
      local VibAttr = jImport('android.os.VibrationAttributes')
      if VibAttr then
        local usage = VibAttr.USAGE_ACCESSIBILITY or VibAttr.USAGE_TOUCH or 66
        local okA, attrs = jStatic(VibAttr, 'createForUsage', usage)
        if okA and attrs then
          local okRun = pcall(function() vib:vibrate(effect, attrs) end)
          if okRun then return true end
        end
      end

      local okRun = pcall(function() vib:vibrate(effect) end)
      if okRun then return true end
    end

    -- Legacy fallback if VibrationEffect failed
    if type(pattern) == 'number' then
      local okLegacy = pcall(function() vib:vibrate(math.floor(pattern)) end)
      if okLegacy then return true end
    end
  end

  -- Final fallback to SandFly's built-in vibrate
  pcall(sf.vibrate, pattern)
  return false
end

-- ============================================================================
-- Storage, Permissions & File Utilities
-- ============================================================================

local function getFolderPath()
  local Environment = jImport('android.os.Environment')
  if Environment then
    local ok, root = jStatic(Environment, 'getExternalStorageDirectory')
    if ok and root then
      local okP, absPath = pcall(function() return root:getAbsolutePath() end)
      if okP and type(absPath) == 'string' and absPath ~= '' then
        return absPath .. '/' .. FOLDER_NAME
      end
    end
  end
  return '/storage/emulated/0/' .. FOLDER_NAME
end

local function hasRecordAudioPermission(ctx)
  if not ctx then return true end
  local ok, res = pcall(function()
    return ctx:checkSelfPermission('android.permission.RECORD_AUDIO')
  end)
  if ok and type(res) == 'number' then
    return res == 0
  end
  return true
end

local function hasAllFilesAccess()
  local Environment = jImport('android.os.Environment')
  if not Environment then return true end
  local ok, granted = jStatic(Environment, 'isExternalStorageManager')
  if ok and type(granted) == 'boolean' then
    return granted
  end
  return true
end

local function openSandFlyAppSettings(ctx)
  local Intent = jImport('android.content.Intent')
  local Uri = jImport('android.net.Uri')
  if not ctx or not Intent or not Uri then return end
  pcall(function()
    local pkg = ctx:getPackageName()
    local okU, pkgUri = jStatic(Uri, 'parse', 'package:' .. tostring(pkg))
    if not okU or not pkgUri then return end
    local intent = java.new(Intent, 'android.settings.APPLICATION_DETAILS_SETTINGS', pkgUri)
    intent:addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
    ctx:startActivity(intent)
  end)
end

local function ensureRecordingFolder()
  if not hasAllFilesAccess() then
    pcall(sf.files.list, FOLDER_NAME)
    if not hasAllFilesAccess() then
      return nil, 'All files access is required to save in ' .. FOLDER_NAME
    end
  end

  local File = jImport('java.io.File')
  if not File then
    return nil, 'Java File class unavailable'
  end

  local folderPath = getFolderPath()
  local dir = java.new(File, folderPath)
  if not dir:exists() then
    dir:mkdirs()
  end
  if not dir:exists() or not dir:isDirectory() then
    return nil, 'Could not create folder: ' .. FOLDER_NAME
  end

  return folderPath, nil
end

local function trim(s)
  if type(s) ~= 'string' then return '' end
  return (s:match('^%s*(.-)%s*$'))
end

local function say(text)
  if text and text ~= '' then
    pcall(sf.speak, text, { interrupt = true })
  end
end

local function muteSpeechBriefly(ms)
  pcall(sf.feedback.mute, { speech = true, sounds = true, vibration = false }, ms or 500)
  pcall(sf.speech.stop)
end

local function unmuteSpeech()
  pcall(sf.feedback.unmute)
end

local function saveLastFile(path, name)
  state.lastPath = path or ''
  state.lastName = name or ''
  if sf.storage and type(sf.storage.set) == 'function' then
    pcall(sf.storage.set, STORAGE_LAST_PATH, state.lastPath)
    pcall(sf.storage.set, STORAGE_LAST_NAME, state.lastName)
  end
end

local function formatBytes(bytes)
  local n = tonumber(bytes) or 0
  if n >= 1048576 then
    return string.format('%.1f MB', n / 1048576)
  elseif n >= 1024 then
    return string.format('%.0f KB', n / 1024)
  end
  return tostring(n) .. ' B'
end

local function sanitizeFileName(raw)
  local name = trim(raw or '')
  name = name:gsub('[\\/:%*%?"<>|%c]', '_')
  name = name:gsub('%s+', ' ')
  name = trim(name)
  if name == '' then return '' end
  if name:lower():sub(-4) ~= '.m4a' then
    name = name .. '.m4a'
  end
  return name
end

local function scanMediaFile(ctx, filePath)
  if not ctx or not filePath then return end
  local MSC = jImport('android.media.MediaScannerConnection')
  local Array = jImport('java.lang.reflect.Array')
  local StringCls = jImport('java.lang.String')
  if not MSC or not Array or not StringCls then return end

  local okP, paths = jStatic(Array, 'newInstance', StringCls, 1)
  local okM, mimes = jStatic(Array, 'newInstance', StringCls, 1)
  if not okP or not okM then return end

  jStatic(Array, 'set', paths, 0, filePath)
  jStatic(Array, 'set', mimes, 0, 'audio/mp4')
  jStatic(MSC, 'scanFile', ctx, paths, mimes, nil)
end

local function listRecordings()
  local folderPath = getFolderPath()
  local results = {}

  local okList, entries = pcall(sf.files.list, FOLDER_NAME)
  if okList and type(entries) == 'table' then
    for _, e in ipairs(entries) do
      if e and not e.folder and type(e.name) == 'string' and e.name:lower():sub(-4) == '.m4a' then
        results[#results + 1] = {
          name = e.name,
          path = folderPath .. '/' .. e.name,
          size = e.size or 0,
          modified = e.modified or 0,
        }
      end
    end
  else
    local File = jImport('java.io.File')
    local Array = jImport('java.lang.reflect.Array')
    if File and Array then
      pcall(function()
        local dir = java.new(File, folderPath)
        if dir:exists() and dir:isDirectory() then
          local files = dir:listFiles()
          if files then
            local okLen, len = jStatic(Array, 'getLength', files)
            if okLen and type(len) == 'number' then
              for i = 0, len - 1 do
                local okG, f = jStatic(Array, 'get', files, i)
                if okG and f and f:isFile() then
                  local fname = tostring(f:getName())
                  if fname:lower():sub(-4) == '.m4a' then
                    results[#results + 1] = {
                      name = fname,
                      path = tostring(f:getAbsolutePath()),
                      size = tonumber(f:length()) or 0,
                      modified = math.floor((tonumber(f:lastModified()) or 0) / 1000),
                    }
                  end
                end
              end
            end
          end
        end
      end)
    end
  end

  table.sort(results, function(a, b)
    if a.modified ~= b.modified then
      return a.modified > b.modified
    end
    return a.name > b.name
  end)

  return results
end

local function fileExists(path)
  if not path or path == '' then return false end
  local File = jImport('java.io.File')
  if not File then return false end
  local ok, exists = pcall(function()
    return java.new(File, path):exists()
  end)
  return ok and exists == true
end

local function closeRecorderWindowSilent()
  if state.window and not state.window.closed then
    pcall(function() state.window:close() end)
    state.window = nil
    return true
  end
  state.window = nil
  return false
end

-- Forward declarations for window functions
local refreshRecorderWindow
local openRecorderWindow

-- ============================================================================
-- Preview Playback Engine (Android MediaPlayer)
-- ============================================================================

local function stopPreview()
  if state.player then
    pcall(function()
      if state.player:isPlaying() then
        state.player:stop()
      end
    end)
    pcall(function() state.player:release() end)
    state.player = nil
  end
  state.playingPath = nil
end

local function isPreviewPlayingPath(path)
  if not state.player or state.playingPath ~= path then
    return false
  end
  local ok, playing = pcall(function() return state.player:isPlaying() end)
  if ok and playing then
    return true
  end
  stopPreview()
  return false
end

local function togglePlayFile(path, name)
  if state.status ~= 'idle' then
    vibrateCue(VIBE_ERROR)
    say('Stop recording before playing')
    return
  end

  if not fileExists(path) then
    vibrateCue(VIBE_ERROR)
    say('Recording file not found')
    return
  end

  if isPreviewPlayingPath(path) then
    stopPreview()
    say('Playback stopped')
    return
  end

  stopPreview()

  local MediaPlayer = jImport('android.media.MediaPlayer')
  if not MediaPlayer then
    say('Audio player unavailable')
    return
  end

  local ok, err = pcall(function()
    local mp = java.new(MediaPlayer)
    mp:setDataSource(path)
    mp:prepare()
    mp:start()
    state.player = mp
    state.playingPath = path
  end)

  if not ok then
    stopPreview()
    sf.log.error('Preview playback failed: ' .. tostring(err))
    say('Could not play recording')
  end
end

-- ============================================================================
-- Core Silent Background M4A Recording Engine (Android MediaRecorder)
-- ============================================================================

local function releaseRecorderSafe()
  if state.recorder then
    pcall(function() state.recorder:reset() end)
    pcall(function() state.recorder:release() end)
    state.recorder = nil
  end
end

local function createAndPrepareRecorder(ctx, filePath, channels)
  local MediaRecorder = jImport('android.media.MediaRecorder')
  if not MediaRecorder then
    return nil, 'MediaRecorder unavailable'
  end

  local rec = nil
  if ctx then
    local okNew, r = pcall(java.new, MediaRecorder, ctx)
    if okNew and r then rec = r end
  end
  if not rec then
    local okNew, r = pcall(java.new, MediaRecorder)
    if okNew and r then rec = r end
  end
  if not rec then
    return nil, 'Could not initialize MediaRecorder'
  end

  local bitrateBps = math.floor((cfg.bitrate or 120) * 1000)
  local sampleRate = math.floor(cfg.sampleRate or 44100)
  local audioSource = math.floor(cfg.audioSource or 1)
  local ch = math.floor(channels or 1)

  local okPrep, errPrep = pcall(function()
    rec:setAudioSource(audioSource)
    rec:setOutputFormat(2) -- OutputFormat.MPEG_4 (.m4a)
    rec:setAudioEncoder(3) -- AudioEncoder.AAC
    rec:setAudioChannels(ch)
    rec:setAudioSamplingRate(sampleRate)
    rec:setAudioEncodingBitRate(bitrateBps)
    rec:setOutputFile(filePath)
    rec:prepare()
  end)

  if not okPrep then
    pcall(function() rec:release() end)
    return nil, tostring(errPrep)
  end

  return rec, nil
end

local function startRecording()
  if state.status ~= 'idle' then
    vibrateCue(VIBE_ERROR)
    return false
  end

  stopPreview()

  local ctx = getAppContext()
  if ctx and not hasRecordAudioPermission(ctx) then
    vibrateCue(VIBE_ERROR)
    say('SandFly needs Microphone permission. Opening app settings.')
    openSandFlyAppSettings(ctx)
    return false
  end

  local folderPath, folderErr = ensureRecordingFolder()
  if not folderPath then
    vibrateCue(VIBE_ERROR)
    say(folderErr or 'Storage permission required')
    return false
  end

  local fileName = 'KTS_Rec_' .. os.date('%Y%m%d_%H%M%S') .. '.m4a'
  local filePath = folderPath .. '/' .. fileName

  local rec, err = createAndPrepareRecorder(ctx, filePath, cfg.channels)
  if not rec and cfg.channels == 2 then
    sf.log.warn('Stereo prepare failed, retrying Mono: ' .. tostring(err))
    rec, err = createAndPrepareRecorder(ctx, filePath, 1)
  end

  if not rec then
    vibrateCue(VIBE_ERROR)
    sf.log.error('MediaRecorder prepare failed: ' .. tostring(err))
    say('Could not start recording. Check microphone permission.')
    return false
  end

  -- Keep recorder in the background: if its window was open, close it silently first
  muteSpeechBriefly(950)
  if closeRecorderWindowSilent() then
    sf.sleep(240)
  end

  -- Vibrate BEFORE mic starts, and wait for vibration motor to settle completely
  vibrateCue(VIBE_START)
  sf.sleep(220)

  state.recorder = rec
  state.currentPath = filePath
  state.currentName = fileName
  state.status = 'recording'

  local okStart, errStart = pcall(function() rec:start() end)
  if not okStart then
    releaseRecorderSafe()
    state.status = 'idle'
    state.currentPath = nil
    state.currentName = nil
    unmuteSpeech()
    vibrateCue(VIBE_ERROR)
    sf.log.error('MediaRecorder start failed: ' .. tostring(errStart))
    say('Could not start recording')
    return false
  end

  -- Unmute immediately after start so screen reader speaks & records normally for tutorials
  sf.sleep(60)
  unmuteSpeech()
  return true
end

local function pauseRecording()
  if state.status ~= 'recording' or not state.recorder then
    vibrateCue(VIBE_ERROR)
    return false
  end

  -- Pause MediaRecorder FIRST so nothing leaks into the recording; stay in background
  local okPause, errPause = pcall(function() state.recorder:pause() end)
  if not okPause then
    vibrateCue(VIBE_ERROR)
    sf.log.error('MediaRecorder pause failed: ' .. tostring(errPause))
    return false
  end

  state.status = 'paused'

  muteSpeechBriefly(550)
  vibrateCue(VIBE_PAUSE)
  sf.sleep(250)
  unmuteSpeech()
  return true
end

local function resumeRecording()
  if state.status ~= 'paused' or not state.recorder then
    vibrateCue(VIBE_ERROR)
    return false
  end

  -- Mute & vibrate BEFORE resuming mic; stay completely in background
  muteSpeechBriefly(700)
  vibrateCue(VIBE_RESUME)
  sf.sleep(310)

  state.status = 'recording'

  local okRes, errRes = pcall(function() state.recorder:resume() end)
  if not okRes then
    state.status = 'paused'
    unmuteSpeech()
    vibrateCue(VIBE_ERROR)
    sf.log.error('MediaRecorder resume failed: ' .. tostring(errRes))
    return false
  end

  sf.sleep(60)
  unmuteSpeech()
  return true
end

local function stopRecording()
  if state.status == 'idle' or not state.recorder then
    vibrateCue(VIBE_ERROR)
    return false
  end

  local savedPath = state.currentPath
  local savedName = state.currentName
  local rec = state.recorder

  state.recorder = nil
  state.status = 'idle'
  state.currentPath = nil
  state.currentName = nil

  -- Stop MediaRecorder IMMEDIATELY first so zero sound leaks into the end of the file
  local okStop, errStop = pcall(function() rec:stop() end)
  pcall(function() rec:reset() end)
  pcall(function() rec:release() end)

  muteSpeechBriefly(550)

  if okStop and savedPath and fileExists(savedPath) then
    saveLastFile(savedPath, savedName)
    scanMediaFile(getAppContext(), savedPath)
    vibrateCue(VIBE_STOP)
    sf.sleep(300)
    unmuteSpeech()

    -- Bring KTS Voice Recorder to the front now that recording is completely finished
    if cfg.openWindowOnStop then
      openRecorderWindow()
    else
      refreshRecorderWindow(true)
    end
    return true
  else
    if savedPath then
      local File = jImport('java.io.File')
      if File then
        pcall(function() java.new(File, savedPath):delete() end)
      end
    end
    vibrateCue(VIBE_ERROR)
    sf.log.warn('Recording stopped with error or empty file: ' .. tostring(errStop))
    sf.sleep(260)
    unmuteSpeech()
    refreshRecorderWindow(true)
    return false
  end
end

local function toggleStartStop()
  if state.status == 'idle' then
    startRecording()
  else
    stopRecording()
  end
end

local function togglePauseResume()
  if state.status == 'recording' then
    pauseRecording()
  elseif state.status == 'paused' then
    resumeRecording()
  else
    vibrateCue(VIBE_ERROR)
  end
end

-- ============================================================================
-- Rename, Delete & Android Share Sheet (content:// MediaStore URI)
-- ============================================================================

local function renameFile(oldPath, oldName)
  if state.status ~= 'idle' and state.currentPath == oldPath then
    say('Stop recording before renaming')
    return false
  end

  if not fileExists(oldPath) then
    say('Recording file not found')
    return false
  end

  local baseName = (oldName or ''):gsub('%.[mM]4[aA]$', '')
  local okPrompt, entered = pcall(sf.ui.prompt, 'Rename recording', {
    text = baseName,
    hint = 'Enter new file name',
  })

  if not okPrompt or not entered then return false end

  local newName = sanitizeFileName(entered)
  if newName == '' then
    say('Invalid file name')
    return false
  end
  if newName == oldName then
    say('Name unchanged')
    return false
  end

  local folderPath = getFolderPath()
  local newPath = folderPath .. '/' .. newName

  if fileExists(newPath) then
    say('A recording with that name already exists')
    return false
  end

  if isPreviewPlayingPath(oldPath) then
    stopPreview()
  end

  local File = jImport('java.io.File')
  local okRen, renamed = pcall(function()
    local src = java.new(File, oldPath)
    local dst = java.new(File, newPath)
    return src:renameTo(dst)
  end)

  if okRen and renamed then
    if state.lastPath == oldPath then
      saveLastFile(newPath, newName)
    end
    local ctx = getAppContext()
    scanMediaFile(ctx, oldPath)
    scanMediaFile(ctx, newPath)
    refreshRecorderWindow(true)
    say('Renamed to ' .. newName:gsub('%.[mM]4[aA]$', ''))
    return true
  end

  say('Could not rename file')
  return false
end

local function deleteFile(filePath, fileName)
  if state.status ~= 'idle' and state.currentPath == filePath then
    say('Stop recording before deleting')
    return false
  end

  local okConf, confirmed = pcall(sf.ui.confirm, 'Delete ' .. (fileName or 'this recording') .. '?', {
    title = 'Delete recording',
    ok = 'Delete',
    cancel = 'Cancel',
  })
  if not okConf or not confirmed then return false end

  if isPreviewPlayingPath(filePath) then
    stopPreview()
  end

  local File = jImport('java.io.File')
  local okDel, deleted = pcall(function()
    return java.new(File, filePath):delete()
  end)

  if okDel and deleted then
    if state.lastPath == filePath then
      saveLastFile('', '')
    end
    scanMediaFile(getAppContext(), filePath)
    refreshRecorderWindow(true)
    say('Deleted')
    return true
  end

  say('Could not delete file')
  return false
end

local function queryMediaStoreAudioUri(ctx, filePath, fileName)
  local MediaStoreAudio = jImport('android.provider.MediaStore$Audio$Media')
  local ContentUris = jImport('android.content.ContentUris')
  local Array = jImport('java.lang.reflect.Array')
  local StringCls = jImport('java.lang.String')
  if not ctx or not MediaStoreAudio or not ContentUris or not Array or not StringCls then
    return nil
  end

  local function runQuery(whereClause, argVal)
    local found = nil
    pcall(function()
      local cr = ctx:getContentResolver()
      local baseUri = MediaStoreAudio.EXTERNAL_CONTENT_URI
      local okP, proj = jStatic(Array, 'newInstance', StringCls, 1)
      local okA, args = jStatic(Array, 'newInstance', StringCls, 1)
      if not okP or not okA then return end

      jStatic(Array, 'set', proj, 0, '_id')
      jStatic(Array, 'set', args, 0, argVal)

      local cursor = cr:query(baseUri, proj, whereClause, args, '_id DESC')
      if cursor then
        if cursor:moveToFirst() then
          local id = cursor:getLong(0)
          local okU, uri = jStatic(ContentUris, 'withAppendedId', baseUri, id)
          if okU and uri then found = uri end
        end
        cursor:close()
      end
    end)
    return found
  end

  local uri = runQuery('_data=?', filePath)
  if not uri and fileName and fileName ~= '' then
    uri = runQuery('_display_name=?', fileName)
  end
  return uri
end

local function publishShareableMediaUri(ctx, filePath, fileName)
  local MediaStoreAudio = jImport('android.provider.MediaStore$Audio$Media')
  local ContentValues = jImport('android.content.ContentValues')
  local FileInputStream = jImport('java.io.FileInputStream')
  local Array = jImport('java.lang.reflect.Array')
  local ByteCls = jImport('java.lang.Byte')
  local IntegerCls = jImport('java.lang.Integer')
  if not ctx or not MediaStoreAudio or not ContentValues or not FileInputStream or not Array or not ByteCls then
    return nil
  end

  local function tryInsert(relPath)
    local outUri = nil
    local ok, err = pcall(function()
      local cr = ctx:getContentResolver()
      local values = java.new(ContentValues)
      values:put('_display_name', fileName)
      values:put('mime_type', 'audio/mp4')
      values:put('relative_path', relPath)
      if IntegerCls then
        local okI, oneVal = jStatic(IntegerCls, 'valueOf', 1)
        if okI and oneVal then values:put('is_pending', oneVal) end
      end

      local uri = cr:insert(MediaStoreAudio.EXTERNAL_CONTENT_URI, values)
      if not uri then return end

      local ins = java.new(FileInputStream, filePath)
      local outs = cr:openOutputStream(uri)
      if outs then
        local okBuf, buf = jStatic(Array, 'newInstance', ByteCls.TYPE, 16384)
        if okBuf and buf then
          while true do
            local n = ins:read(buf)
            if not n or n < 0 then break end
            outs:write(buf, 0, n)
          end
          outs:flush()
        end
        outs:close()
      end
      ins:close()

      if IntegerCls then
        local okZ, zeroVal = jStatic(IntegerCls, 'valueOf', 0)
        if okZ and zeroVal then
          local doneVals = java.new(ContentValues)
          doneVals:put('is_pending', zeroVal)
          cr:update(uri, doneVals, nil, nil)
        end
      end
      outUri = uri
    end)
    if not ok then
      sf.log.warn('MediaStore insert (' .. relPath .. ') failed: ' .. tostring(err))
    end
    return outUri
  end

  return tryInsert('Recordings/' .. FOLDER_NAME .. '/') or tryInsert('Music/' .. FOLDER_NAME .. '/')
end

local function shareFile(filePath, fileName)
  if state.status ~= 'idle' and state.currentPath == filePath then
    say('Stop recording before sharing')
    return false
  end

  if not fileExists(filePath) then
    say('Recording file not found')
    return false
  end

  local ctx = getAppContext()
  local Intent = jImport('android.content.Intent')
  if not ctx then
    sf.log.error('Share failed: Android Context could not be resolved')
    say('Share failed. Context unavailable')
    return false
  end
  if not Intent then
    sf.log.error('Share failed: android.content.Intent unavailable')
    say('Share unavailable')
    return false
  end

  local contentUri = queryMediaStoreAudioUri(ctx, filePath, fileName)

  if not contentUri then
    scanMediaFile(ctx, filePath)
    for _ = 1, 5 do
      sf.sleep(220)
      contentUri = queryMediaStoreAudioUri(ctx, filePath, fileName)
      if contentUri then break end
    end
  end

  if not contentUri then
    contentUri = publishShareableMediaUri(ctx, filePath, fileName)
  end

  if not contentUri then
    sf.log.error('Share failed: could not obtain content:// URI for ' .. tostring(filePath))
    say('Could not prepare audio file for sharing')
    return false
  end

  local okShare, errShare = pcall(function()
    local intent = java.new(Intent, Intent.ACTION_SEND)
    intent:setType('audio/mp4')
    intent:putExtra(Intent.EXTRA_STREAM, contentUri)
    intent:addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)

    local ClipData = jImport('android.content.ClipData')
    if ClipData then
      local okCD, cd = jStatic(ClipData, 'newRawUri', fileName or 'recording', contentUri)
      if okCD and cd then
        pcall(function() intent:setClipData(cd) end)
      end
    end

    local okCh, chooser = jStatic(Intent, 'createChooser', intent, 'Share ' .. (fileName or 'recording'))
    local launchIntent = (okCh and chooser) or intent
    launchIntent:addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
    launchIntent:addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
    ctx:startActivity(launchIntent)
  end)

  if not okShare then
    sf.log.error('Share startActivity failed: ' .. tostring(errShare))
    say('Could not open share sheet')
    return false
  end

  return true
end

local function resolveLastRecording()
  if state.lastPath ~= '' and fileExists(state.lastPath) then
    return state.lastPath, state.lastName
  end
  local files = listRecordings()
  if #files > 0 then
    saveLastFile(files[1].path, files[1].name)
    return files[1].path, files[1].name
  end
  return nil, nil
end

-- ============================================================================
-- KTS Voice Recorder Window (Opens on Stop or Manual Open Command)
-- ============================================================================

local function buildStatusSummary()
  local chLabel = cfg.channels == 2 and 'Stereo' or 'Mono'
  local khz = cfg.sampleRate == 48000 and '48 kHz' or '44.1 kHz'
  local quality = tostring(cfg.bitrate) .. ' kbps, ' .. chLabel .. ', ' .. khz
  if state.status == 'recording' then
    return 'Status: Recording (' .. quality .. ')'
  elseif state.status == 'paused' then
    return 'Status: Paused (' .. quality .. ')'
  end
  return 'Ready (' .. quality .. ') | Folder: ' .. FOLDER_NAME
end

local function buildLatestLabel()
  local _, name = resolveLastRecording()
  if name and name ~= '' then
    return 'Latest: ' .. name:gsub('%.[mM]4[aA]$', '')
  end
  return 'Latest: None'
end

local function buildRecordingListItems()
  local files = listRecordings()
  local out = {}
  for _, f in ipairs(files) do
    out[#out + 1] = {
      value = f.name,
      label = f.name:gsub('%.[mM]4[aA]$', '') .. ' (' .. formatBytes(f.size) .. ')',
    }
  end
  return out
end

refreshRecorderWindow = function(reloadFiles)
  local w = state.window
  if not w or w.closed then return end

  pcall(function()
    local hasLast = resolveLastRecording() ~= nil
    w:set('status_lbl', { label = buildStatusSummary() })
    w:set('latest_lbl', { label = buildLatestLabel() })
    w:set('btn_play_last', { enabled = hasLast and state.status == 'idle' })
    w:set('btn_rename_last', { enabled = hasLast and state.status == 'idle' })
    w:set('btn_share_last', { enabled = hasLast and state.status == 'idle' })
    w:set('btn_delete_last', { enabled = hasLast and state.status == 'idle' })

    if state.status == 'idle' then
      w:set('btn_start_stop', { label = 'Start recording (Background)' })
    else
      w:set('btn_start_stop', { label = 'Stop recording' })
    end

    if reloadFiles then
      w:set('rec_list', { items = buildRecordingListItems() })
    end
  end)
end

local function openQualityDialog()
  if state.status ~= 'idle' then
    say('Stop recording to change quality settings')
    return
  end

  local chLabel = cfg.channels == 2 and 'Stereo' or 'Mono'
  local srcLabel = cfg.audioSource == 5 and 'Camcorder' or (cfg.audioSource == 0 and 'System Default' or 'Microphone')

  local choices = {
    { value = 'bitrate', label = 'Bitrate: ' .. tostring(cfg.bitrate) .. ' kbps' },
    { value = 'channels', label = 'Channels: ' .. chLabel },
    { value = 'sample', label = 'Sample rate: ' .. tostring(cfg.sampleRate) .. ' Hz' },
    { value = 'source', label = 'Audio source: ' .. srcLabel },
  }

  local ok, pick = pcall(sf.ui.choose, 'Quality settings', choices)
  if not ok or not pick then return end

  if pick == 'bitrate' then
    local bOpts = {
      { value = '64', label = '64 kbps (Compact)' },
      { value = '96', label = '96 kbps (Standard)' },
      { value = '120', label = '120 kbps (High)' },
      { value = '128', label = '128 kbps (Very High)' },
      { value = '192', label = '192 kbps (Studio)' },
    }
    local okB, bVal = pcall(sf.ui.choose, 'Select bitrate', bOpts, { selected = tostring(cfg.bitrate) })
    if okB and bVal then
      cfg.bitrate = tonumber(bVal) or 120
      pcall(sf.settings.set, 'bitrate', tostring(cfg.bitrate))
      refreshRecorderWindow(false)
      say(tostring(cfg.bitrate) .. ' kbps')
    end
  elseif pick == 'channels' then
    local cOpts = {
      { value = '1', label = 'Mono (1 channel)' },
      { value = '2', label = 'Stereo (2 channels)' },
    }
    local okC, cVal = pcall(sf.ui.choose, 'Select channels', cOpts, { selected = tostring(cfg.channels) })
    if okC and cVal then
      cfg.channels = tonumber(cVal) or 1
      pcall(sf.settings.set, 'channels', tostring(cfg.channels))
      refreshRecorderWindow(false)
      say(cfg.channels == 2 and 'Stereo' or 'Mono')
    end
  elseif pick == 'sample' then
    local sOpts = {
      { value = '44100', label = '44.1 kHz (Standard)' },
      { value = '48000', label = '48 kHz (High)' },
    }
    local okS, sVal = pcall(sf.ui.choose, 'Select sample rate', sOpts, { selected = tostring(cfg.sampleRate) })
    if okS and sVal then
      cfg.sampleRate = tonumber(sVal) or 44100
      pcall(sf.settings.set, 'sampleRate', tostring(cfg.sampleRate))
      refreshRecorderWindow(false)
      say(cfg.sampleRate == 48000 and '48 kilohertz' or '44.1 kilohertz')
    end
  elseif pick == 'source' then
    local aOpts = {
      { value = '1', label = 'Microphone (Default)' },
      { value = '5', label = 'Camcorder (Wide / Loud speaker capture)' },
      { value = '0', label = 'System Default' },
    }
    local okA, aVal = pcall(sf.ui.choose, 'Select audio source', aOpts, { selected = tostring(cfg.audioSource) })
    if okA and aVal then
      cfg.audioSource = tonumber(aVal) or 1
      pcall(sf.settings.set, 'audioSource', tostring(cfg.audioSource))
      refreshRecorderWindow(false)
      say('Audio source updated')
    end
  end
end

local function openFileActionsMenu(fileName)
  local filePath = getFolderPath() .. '/' .. fileName
  local playing = isPreviewPlayingPath(filePath)
  local choices = {
    { value = 'play', label = playing and 'Stop playback' or 'Play recording' },
    { value = 'rename', label = 'Rename' },
    { value = 'share', label = 'Share' },
    { value = 'delete', label = 'Delete' },
  }
  local ok, choice = pcall(sf.ui.choose, fileName:gsub('%.[mM]4[aA]$', ''), choices)
  if not ok or not choice then return end

  if choice == 'play' then
    togglePlayFile(filePath, fileName)
  elseif choice == 'rename' then
    renameFile(filePath, fileName)
  elseif choice == 'share' then
    shareFile(filePath, fileName)
  elseif choice == 'delete' then
    deleteFile(filePath, fileName)
  end
end

openRecorderWindow = function()
  closeRecorderWindowSilent()
  ensureRecordingFolder()

  local hasLast = resolveLastRecording() ~= nil
  local startStopLbl = state.status == 'idle' and 'Start recording (Background)' or 'Stop recording'

  local formConfig = {
    title = 'Recorder',
    activity = true,
    items = {
      { type = 'label', id = 'latest_lbl', label = buildLatestLabel() },
      {
        type = 'button',
        id = 'btn_play_last',
        label = 'Play / Stop latest',
        enabled = hasLast and state.status == 'idle',
        onClick = function()
          local p, n = resolveLastRecording()
          if p then togglePlayFile(p, n) else say('No recordings found') end
        end,
      },
      {
        type = 'button',
        id = 'btn_rename_last',
        label = 'Rename latest',
        enabled = hasLast and state.status == 'idle',
        onClick = function()
          local p, n = resolveLastRecording()
          if p then renameFile(p, n) else say('No recordings found') end
        end,
      },
      {
        type = 'button',
        id = 'btn_share_last',
        label = 'Share latest',
        enabled = hasLast and state.status == 'idle',
        onClick = function()
          local p, n = resolveLastRecording()
          if p then shareFile(p, n) else say('No recordings found') end
        end,
      },
      {
        type = 'button',
        id = 'btn_delete_last',
        label = 'Delete latest',
        enabled = hasLast and state.status == 'idle',
        onClick = function()
          local p, n = resolveLastRecording()
          if p then deleteFile(p, n) else say('No recordings found') end
        end,
      },
      { type = 'heading', id = 'h_controls', label = 'Recorder & Quality' },
      { type = 'label', id = 'status_lbl', label = buildStatusSummary() },
      {
        type = 'button',
        id = 'btn_start_stop',
        label = startStopLbl,
        onClick = function()
          toggleStartStop()
        end,
      },
      {
        type = 'button',
        id = 'btn_quality',
        label = 'Quality settings (Bitrate, Mono/Stereo)',
        onClick = function()
          openQualityDialog()
        end,
      },
      { type = 'heading', id = 'h_files', label = 'All saved recordings' },
      {
        type = 'items',
        id = 'rec_list',
        label = 'Recordings',
        items = buildRecordingListItems(),
        empty = 'No recordings in ' .. FOLDER_NAME .. ' yet',
        actions = { 'Play / Stop', 'Rename', 'Share', 'Delete' },
        onSelect = function(fileName)
          local path = getFolderPath() .. '/' .. fileName
          togglePlayFile(path, fileName)
        end,
        onLongPress = function(fileName)
          openFileActionsMenu(fileName)
        end,
        onAction = function(action, fileName)
          local path = getFolderPath() .. '/' .. fileName
          if action == 'Play / Stop' then
            togglePlayFile(path, fileName)
          elseif action == 'Rename' then
            renameFile(path, fileName)
          elseif action == 'Share' then
            shareFile(path, fileName)
          elseif action == 'Delete' then
            deleteFile(path, fileName)
          end
        end,
      },
      {
        type = 'button',
        id = 'btn_refresh',
        label = 'Refresh recordings list',
        onClick = function()
          refreshRecorderWindow(true)
          say('List refreshed')
        end,
      },
    },
    onClose = function()
      state.window = nil
    end,
  }

  local okWin, win = pcall(sf.ui.window, formConfig)
  if not okWin or not win then
    formConfig.activity = nil
    okWin, win = pcall(sf.ui.window, formConfig)
  end

  if okWin and win then
    state.window = win
  else
    sf.log.error('Could not open recorder window: ' .. tostring(win))
    say('Could not open recorder window')
  end
end

-- ============================================================================
-- Hooks, Reading Control & Commands
-- ============================================================================

sf.onSettingChange(function(key, value)
  if key == 'bitrate' then
    cfg.bitrate = tonumber(value) or 120
  elseif key == 'channels' then
    cfg.channels = tonumber(value) or 1
  elseif key == 'sampleRate' then
    cfg.sampleRate = tonumber(value) or 44100
  elseif key == 'audioSource' then
    cfg.audioSource = tonumber(value) or 1
  elseif key == 'openWindowOnStop' then
    cfg.openWindowOnStop = value ~= false
  elseif key == 'enableReadingControl' then
    cfg.enableReadingControl = value ~= false
  end
  refreshRecorderWindow(false)
end)

-- Instant (< 0.1 ms) dedicated Reading Control usable from any app
sf.onReadingControl('kts_voice_recorder', function()
  if not cfg.enableReadingControl then return nil end

  local actions = {}
  if state.status == 'idle' then
    actions[#actions + 1] = { title = 'Start recording', run = startRecording }
  elseif state.status == 'recording' then
    actions[#actions + 1] = { title = 'Pause recording', run = pauseRecording }
    actions[#actions + 1] = { title = 'Stop recording', run = stopRecording }
  elseif state.status == 'paused' then
    actions[#actions + 1] = { title = 'Resume recording', run = resumeRecording }
    actions[#actions + 1] = { title = 'Stop recording', run = stopRecording }
  end

  if state.status == 'idle' and state.lastName ~= '' then
    actions[#actions + 1] = {
      title = 'Play / Stop last recording',
      run = function()
        local p, n = resolveLastRecording()
        if p then togglePlayFile(p, n) else say('No recordings found') end
      end,
    }
    actions[#actions + 1] = {
      title = 'Rename last recording',
      run = function()
        local p, n = resolveLastRecording()
        if p then renameFile(p, n) else say('No recordings found') end
      end,
    }
    actions[#actions + 1] = {
      title = 'Share last recording',
      run = function()
        local p, n = resolveLastRecording()
        if p then shareFile(p, n) else say('No recordings found') end
      end,
    }
  end

  actions[#actions + 1] = { title = 'Open KTS Voice Recorder', run = openRecorderWindow }
  actions[#actions + 1] = { title = 'Quality settings', run = openQualityDialog }

  return actions
end)

sf.onCommand('recOpenWindow', openRecorderWindow)
sf.onCommand('recStartStop', toggleStartStop)
sf.onCommand('recPauseResume', togglePauseResume)
sf.onCommand('recStart', startRecording)
sf.onCommand('recPause', pauseRecording)
sf.onCommand('recResume', resumeRecording)
sf.onCommand('recStop', stopRecording)

sf.onCommand('recPlayLast', function()
  local p, n = resolveLastRecording()
  if p then togglePlayFile(p, n) else say('No recordings found') end
end)

sf.onCommand('recRenameLast', function()
  local p, n = resolveLastRecording()
  if p then renameFile(p, n) else say('No recordings found') end
end)

sf.onCommand('recShareLast', function()
  local p, n = resolveLastRecording()
  if p then shareFile(p, n) else say('No recordings found') end
end)
