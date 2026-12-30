local manifest = {
  id = 'shihabudheen.kts-tv-radio',
  name = 'KTS TV Radio',
  author = 'Shihabudheen K.T',
  version = '2.10',
  minApiVersion = 8,
  testedApiVersion = 10,
  keepLoaded = true,
  description = 'Plays Malayalam news television channels, All India Radio Malayalam stations from the official Akashvani list, community radios, sports channels and your own favourites, and records what plays as an M4A file. Calls and other audio are handled, so the stream pauses for a call and comes back after it.\n\nFeatures:\n- Live Malayalam news channels and AIR Malayalam stations\n- Community radios, sports channels and favourites\n- Play or stop, next or previous station, from a gesture or the Actions menu\n- Record the stream, with pause and resume\n- Audio focus and call handling\n- A reading control for the player\n- A list of the recordings, to play, rename, share or delete',
  permissions = { 'speech', 'input', 'network', 'dialogs', 'java' },
  commands = {
    { id = 'open_tv_radio', title = 'Open KTS TV Radio', menu = true },
    { id = 'toggle_tv_radio', title = 'KTS TV Radio: Play or Stop' },
    { id = 'toggle_record', title = 'KTS TV Radio: Start or Stop Recording' },
    { id = 'pause_resume_record', title = 'KTS TV Radio: Pause or Resume Recording' },
    { id = 'next_station', title = 'KTS TV Radio: Next Station' },
    { id = 'prev_station', title = 'KTS TV Radio: Previous Station' },
  },
  readingControls = {
    { id = 'tv_radio_controls', title = 'TV Radio Controls' },
  },
}

-- Daily updated Akashvani official station list
local AKASHVANI_JSON_URL = 'https://raw.githubusercontent.com/codito/akashvani/master/stations.json'

-- Daily updated Malayalam live TV/News M3U playlist (audio played via MediaPlayer)
local MALAYALAM_NEWS_M3U_URL = 'https://iptv-org.github.io/iptv/languages/mal.m3u'

-- Daily updated Sports TV M3U playlist (audio played via MediaPlayer)
local SPORTS_TV_M3U_URL = 'https://iptv-org.github.io/iptv/categories/sports.m3u'

-- Radio Browser API mirrors for live verified Community & Sports Radio streams
local RADIO_BROWSER_MIRRORS = {
  'https://de1.api.radio-browser.info',
  'https://fi1.api.radio-browser.info',
  'https://at1.api.radio-browser.info',
}

-- Process-wide key to track MediaPlayer even if SandFly reloads the script
local GLOBAL_PLAYER_KEY = 'kts_tv_radio_active_mp'

-- Standard mobile User-Agent so CDNs do not reject playlist/segment requests
local STREAM_UA = 'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.0.0 Mobile Safari/537.36'

local CATEGORIES = {
  { value = 'malayalam_news', label = 'Malayalam News' },
  { value = 'air_malayalam', label = 'AIR Malayalam' },
  { value = 'malayalam_community', label = 'Malayalam Community Radios' },
  { value = 'sports_channels', label = 'Sports Channels' },
  { value = 'favorites', label = 'Favorites' },
}

-- Verified direct streams for Malayalam Community Radios (always listed first)
local CURATED_COMMUNITY_RADIOS = {
  {
    name = 'Radio Nellikka',
    label = 'Radio Nellikka',
    url = 'https://usa20.fastcast4u.com:2130/',
    lang = 'malayalam_community',
    priority = 1,
  },
  {
    name = 'Ente Radio',
    label = 'Ente Radio',
    url = 'https://cast1.my-control-panel.com/proxy/enteradio/stream',
    lang = 'malayalam_community',
    priority = 2,
  },
}

-- Government-approved Malayalam Community Radios in Kerala (search keywords + priority)
local COMMUNITY_RADIO_QUERIES = {
  { query = 'mattoli', match = 'mattoli', priority = 3 },
  { query = 'benziger', match = 'benziger', priority = 4 },
  { query = 'macfast', match = 'macfast', priority = 5 },
  { query = 'media%20village', match = 'media village', priority = 6 },
  { query = 'radio%20dc', match = 'radio dc', priority = 7 },
  { query = 'mangalam', match = 'mangalam', priority = 8 },
  { query = 'neythal', match = 'neythal', priority = 9 },
  { query = 'janvani', match = 'janvani', priority = 10 },
  { query = 'hello%20radio', match = 'hello radio', priority = 11 },
  { query = 'radio%20kochi', match = 'radio kochi', priority = 12 },
  { query = 'ahalia', match = 'ahalia', priority = 13 },
  { query = 'global%20radio', match = 'global radio', priority = 14 },
  { query = 'sargakshetra', match = 'sargakshetra', priority = 15 },
  { query = 'radio%20malabar', match = 'malabar', priority = 16 },
}

-- Verified fallback Malayalam news stream if M3U list is temporarily unreachable
local MALAYALAM_NEWS_FALLBACK = {
  {
    name = 'Asianet News',
    label = 'Asianet News (Live Audio)',
    url = 'https://cdn.pishow.tv/ott/live/1297/master.m3u8',
    lang = 'malayalam_news',
  },
}

-- Verified fallback links if GitHub Akashvani list is temporarily unreachable
local AIR_MALAYALAM_FALLBACK = {
  {
    name = 'AIR Thiruvananthapuram',
    label = 'AIR Thiruvananthapuram',
    url = 'https://air.pc.cdn.bitgravity.com/air/live/pbaudio230/playlist.m3u8',
    lang = 'air_malayalam',
  },
  {
    name = 'AIR Ananthapuri FM',
    label = 'AIR Ananthapuri FM',
    url = 'https://air.pc.cdn.bitgravity.com/air/live/pbaudio229/playlist.m3u8',
    lang = 'air_malayalam',
  },
  {
    name = 'AIR Devikulam',
    label = 'AIR Devikulam',
    url = 'https://air.pc.cdn.bitgravity.com/air/live/pbaudio228/playlist.m3u8',
    lang = 'air_malayalam',
  },
}

-- AAC ADTS sampling frequency table
local ADTS_SAMPLE_RATES = {
  [0] = 96000, [1] = 88200, [2] = 64000, [3] = 48000,
  [4] = 44100, [5] = 32000, [6] = 24000, [7] = 22050,
  [8] = 16000, [9] = 12000, [10] = 11025, [11] = 8000,
}

-- Base64 helpers for binary-safe Lua <-> Java transfer (yield frequently to prevent 2s timeout)
local B64_CHARS = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'
local B64_DEC = {}
for i = 1, #B64_CHARS do
  B64_DEC[B64_CHARS:byte(i)] = i - 1
end

local function base64Decode(str)
  local out = {}
  local len = #str
  local i = 1
  local n = 0
  local ticks = 0
  while i <= len - 3 do
    local a = B64_DEC[str:byte(i)]
    local b = B64_DEC[str:byte(i + 1)]
    local c = B64_DEC[str:byte(i + 2)]
    local d = B64_DEC[str:byte(i + 3)]
    if a and b then
      local v1 = (a << 2) | (b >> 4)
      if c and d then
        local v2 = ((b & 15) << 4) | (c >> 2)
        local v3 = ((c & 3) << 6) | d
        n = n + 1
        out[n] = string.char(v1, v2, v3)
      elseif c then
        local v2 = ((b & 15) << 4) | (c >> 2)
        n = n + 1
        out[n] = string.char(v1, v2)
      else
        n = n + 1
        out[n] = string.char(v1)
      end
    end
    i = i + 4
    ticks = ticks + 1
    if ticks >= 1000 then
      ticks = 0
      sf.sleep(1)
    end
  end
  return table.concat(out)
end

local function base64Encode(data)
  local out = {}
  local len = #data
  local i = 1
  local n = 0
  while i <= len do
    local b1 = data:byte(i)
    local b2 = data:byte(i + 1)
    local b3 = data:byte(i + 2)
    local c1 = (b1 >> 2) + 1
    local c2 = (((b1 & 3) << 4) | ((b2 or 0) >> 4)) + 1
    local c3 = b2 and ((((b2 & 15) << 2) | ((b3 or 0) >> 6)) + 1) or nil
    local c4 = b3 and ((b3 & 63) + 1) or nil
    n = n + 1
    out[n] = B64_CHARS:sub(c1, c1)
      .. B64_CHARS:sub(c2, c2)
      .. (c3 and B64_CHARS:sub(c3, c3) or '=')
      .. (c4 and B64_CHARS:sub(c4, c4) or '=')
    i = i + 3
  end
  return table.concat(out)
end

-- Player state
local mediaPlayer = nil
local activeProxies = {}
local activeFocusListener = nil
local isPlaying = false
local isBuffering = false
local currentStation = sf.storage.get('last_station', nil)
local currentCat = sf.storage.get('last_cat', 'malayalam_news')
local currentList = {}
local currentIndex = 0
local playToken = 0
local mainWindow = nil
local lastError = 'No errors yet.'

-- Recording state
local isRecording = false
local isRecPaused = false
local recNeedsResync = false
local recStopRequested = false
local recWorkerActive = false
local recToken = 0
local recDurationUs = 0
local recBytesWritten = 0
local recIsDirectStream = false
local recStationName = nil
local recActiveMuxer = nil
local recActiveMuxerStarted = false
local recActiveFrames = 0
local recActiveOutPath = nil
local recActiveOutStream = nil
local recStage = 'idle'

-- Local recording playback state
local recPlayer = nil
local recPlayProxies = {}
local isRecPlaying = false
local postRecWindow = nil

-- Helper to get human-readable category label
local function getCategoryLabel(val)
  for _, entry in ipairs(CATEGORIES) do
    if entry.value == val then return entry.label end
  end
  return tostring(val)
end

-- Helper to read response text safely from sf.fetch
local function getResponseText(res)
  if not res then return nil end
  if type(res.body) == 'string' and res.body ~= '' then
    return res.body
  end
  local tOk, txt = pcall(function() return res:text() end)
  if tOk and type(txt) == 'string' and txt ~= '' then
    return txt
  end
  return nil
end

-- Safely convert Java numeric/Long objects to Lua number
local function toLuaNum(val)
  if val == nil then return nil end
  return tonumber(tostring(val))
end

-- Favorites storage helpers
local function getFavorites()
  local favs = sf.storage.get('favorites', {})
  if type(favs) ~= 'table' then return {} end
  return favs
end

local function saveFavorites(favs)
  sf.storage.set('favorites', favs)
end

local function isFavorite(url)
  if not url then return false end
  local favs = getFavorites()
  for _, s in ipairs(favs) do
    if s.url == url then return true end
  end
  return false
end

local function toggleFavorite(station)
  if not station or not station.url then return false end
  local favs = getFavorites()
  for i, s in ipairs(favs) do
    if s.url == station.url then
      table.remove(favs, i)
      saveFavorites(favs)
      sf.speak('Removed ' .. station.name .. ' from favorites', { interrupt = true })
      return false
    end
  end
  table.insert(favs, {
    name = station.name,
    label = station.label or station.name,
    url = station.url,
    lang = station.lang or currentCat,
  })
  saveFavorites(favs)
  sf.speak('Added ' .. station.name .. ' to favorites', { interrupt = true })
  return true
end

-- Storage cache helpers
local function getCacheKey(cat)
  if cat == 'malayalam_community' then
    return 'cache_v4_' .. cat
  elseif cat == 'malayalam_news' then
    return 'cache_v3_' .. cat
  elseif cat == 'sports_channels' then
    return 'cache_v1_' .. cat
  end
  return 'cache_v1_' .. cat
end

local function getCachedStations(cat)
  local cached = sf.storage.get(getCacheKey(cat), nil)
  if type(cached) == 'table' and #cached > 0 then
    return cached
  end
  return nil
end

local function saveCachedStations(cat, list)
  sf.storage.set(getCacheKey(cat), list)
end

-- AudioManager helper
local function getAudioManager()
  local ok, am = pcall(function()
    local ActivityThread = java.import('android.app.ActivityThread')
    local ctx = ActivityThread:currentApplication()
    return ctx:getSystemService('audio')
  end)
  if ok then return am end
  return nil
end

-- Safely stop and release any MediaPlayer instance
local function killMediaPlayerInstance(mp)
  if not mp then return end
  pcall(function()
    if mp:isPlaying() then
      mp:stop()
    end
  end)
  pcall(function() mp:reset() end)
  pcall(function() mp:release() end)
end

-- Save/clear MediaPlayer in JVM-global System properties to prevent zombie players on reload
local function setGlobalPlayer(mp)
  pcall(function()
    local System = java.import('java.lang.System')
    local props = System:getProperties()
    if mp then
      props:put(GLOBAL_PLAYER_KEY, mp)
    else
      props:remove(GLOBAL_PLAYER_KEY)
    end
  end)
end

local function killGlobalPlayer()
  pcall(function()
    local System = java.import('java.lang.System')
    local props = System:getProperties()
    local oldMp = props:get(GLOBAL_PLAYER_KEY)
    if oldMp then
      props:remove(GLOBAL_PLAYER_KEY)
      killMediaPlayerInstance(oldMp)
    end
  end)
end

-- Format seconds into mm:ss
local function formatDuration(sec)
  sec = math.max(0, math.floor(tonumber(sec) or 0))
  local m = math.floor(sec / 60)
  local s = sec % 60
  return string.format('%02d:%02d', m, s)
end

-- Format bytes into KB or MB
local function formatFileSize(bytes)
  bytes = toLuaNum(bytes) or 0
  if bytes >= 1024 * 1024 then
    return string.format('%.2f MB', bytes / (1024 * 1024))
  end
  return tostring(math.max(1, math.floor(bytes / 1024))) .. ' KB'
end

-- Format a short readable preview of bytes for diagnostics
local function previewBytes(data)
  if type(data) ~= 'string' or #data == 0 then return 'empty' end
  local sample = data:sub(1, 50)
  local printable = sample:gsub('[^%g ]', '.')
  local hex = {}
  for i = 1, math.min(8, #data) do
    hex[i] = string.format('%02X', data:byte(i))
  end
  return 'hex=' .. table.concat(hex, ' ') .. ' txt=' .. printable
end

-- Update UI status safely
local function updateStatusUI()
  if not mainWindow or mainWindow.closed then return end
  local statusText = 'Stopped'
  if isBuffering and currentStation then
    statusText = 'Buffering: ' .. currentStation.name
  elseif isPlaying and currentStation then
    statusText = 'Playing: ' .. currentStation.name
  elseif currentStation then
    statusText = 'Paused: ' .. currentStation.name
  end
  if isRecording then
    local recState = isRecPaused and 'Rec Paused' or 'Recording'
    local progress = recIsDirectStream
      and formatFileSize(recBytesWritten)
      or formatDuration(recDurationUs / 1000000)
    statusText = statusText .. ' | ' .. recState .. ' (' .. progress .. ')'
  end
  pcall(function()
    mainWindow:set('status', { label = 'Status: ' .. statusText })
    mainWindow:set('btn_play_stop', {
      label = (isPlaying or isBuffering) and 'Stop' or 'Play Last Station',
    })
    mainWindow:set('btn_record', {
      label = isRecording and 'Stop Recording' or 'Start Recording',
    })
    mainWindow:set('btn_rec_pause', {
      label = isRecPaused and 'Resume Recording' or 'Pause Recording',
    })
  end)
end

-- Record and announce an error clearly
local function reportError(step, err)
  local detail = tostring(err or 'unknown error')
  lastError = step .. ': ' .. detail
  sf.log.error(lastError)
  local shortDetail = detail:sub(1, 140)
  pcall(sf.speak, 'Error in ' .. step .. '. ' .. shortDetail, { interrupt = true })
end

-- Stop local recording preview player
local function stopRecPlayback(silent)
  if recPlayer then
    local mp = recPlayer
    recPlayer = nil
    killMediaPlayerInstance(mp)
  end
  recPlayProxies = {}
  isRecPlaying = false
  if postRecWindow and not postRecWindow.closed then
    pcall(function()
      postRecWindow:set('btn_rec_play', { label = 'Play Recording' })
    end)
  end
  if not silent then
    sf.speak('Playback stopped', { interrupt = true })
  end
end

-- Cleanly release both local and any orphaned global MediaPlayer, and abandon audio focus
local function releasePlayer()
  if mediaPlayer then
    local mp = mediaPlayer
    mediaPlayer = nil
    killMediaPlayerInstance(mp)
  end
  killGlobalPlayer()

  if activeFocusListener then
    local listener = activeFocusListener
    activeFocusListener = nil
    local am = getAudioManager()
    if am then
      pcall(function() am:abandonAudioFocus(listener) end)
    end
  end

  activeProxies = {}
  isPlaying = false
  isBuffering = false
end

-- Stop radio playback
local function stopRadio(silent)
  playToken = playToken + 1
  releasePlayer()
  updateStatusUI()
  if not silent then
    sf.speak('Stopped', { interrupt = true })
  end
end

-- Request audio focus so incoming phone calls cleanly stop the radio
local function requestAudioFocus()
  local am = getAudioManager()
  if not am then return end
  pcall(function()
    local focusListener = java.proxy('android.media.AudioManager$OnAudioFocusChangeListener', {
      onAudioFocusChange = function(...)
        local args = { ... }
        local focusChange = toLuaNum(args[#args])
        if focusChange == -1 or focusChange == -2 then
          stopRadio(true)
        end
      end,
    })
    activeFocusListener = focusListener
    am:requestAudioFocus(focusListener, 3, 1)
  end)
end

-- Start streaming a station smoothly using prepareAsync
local function playStation(station, index)
  if not station or not station.url or station.url == '' then
    sf.speak('Invalid station URL', { interrupt = true })
    return
  end

  stopRecPlayback(true)
  playToken = playToken + 1
  local myToken = playToken

  releasePlayer()
  currentStation = station
  if index then currentIndex = index end
  sf.storage.set('last_station', station)

  isBuffering = true
  updateStatusUI()
  sf.speak('Connecting to ' .. station.name, { interrupt = true })

  requestAudioFocus()

  local okNew, mp = pcall(function()
    local MediaPlayer = java.import('android.media.MediaPlayer')
    return java.new(MediaPlayer)
  end)
  if not okNew or not mp then
    releasePlayer()
    updateStatusUI()
    reportError('create player', mp)
    return
  end

  pcall(function()
    mp:setAudioStreamType(3)
  end)

  local okListeners, listenerErr = pcall(function()
    local onPrepared = java.proxy('android.media.MediaPlayer$OnPreparedListener', {
      onPrepared = function(...)
        if myToken ~= playToken then
          killMediaPlayerInstance(mp)
          return
        end
        local startOk, startErr = pcall(function() mp:start() end)
        if startOk then
          isBuffering = false
          isPlaying = true
          updateStatusUI()
          pcall(sf.speak, 'Playing ' .. station.name, { interrupt = true })
        else
          releasePlayer()
          updateStatusUI()
          reportError('start playback', startErr)
        end
      end,
    })

    local onError = java.proxy('android.media.MediaPlayer$OnErrorListener', {
      onError = function(...)
        if myToken ~= playToken then
          killMediaPlayerInstance(mp)
          return true
        end
        local args = { ... }
        local n = #args
        local what = n >= 2 and args[n - 1] or '?'
        local extra = n >= 1 and args[n] or '?'
        releasePlayer()
        updateStatusUI()
        reportError('stream error', 'what=' .. tostring(what) .. ', extra=' .. tostring(extra) .. ' on ' .. station.name)
        return true
      end,
    })

    activeProxies = { onPrepared, onError }
    mp:setOnPreparedListener(onPrepared)
    mp:setOnErrorListener(onError)
  end)

  if not okListeners then
    killMediaPlayerInstance(mp)
    releasePlayer()
    updateStatusUI()
    reportError('set listeners', listenerErr)
    return
  end

  local okPrep, prepErr = pcall(function()
    mp:setDataSource(station.url)
    mediaPlayer = mp
    setGlobalPlayer(mp)
    mp:prepareAsync()
  end)

  if not okPrep then
    killMediaPlayerInstance(mp)
    releasePlayer()
    updateStatusUI()
    reportError('prepare stream', prepErr)
  end
end

-- Play a local recorded audio file (.m4a, .mp3, .aac)
local function playRecordedFile(filePath, fileName)
  if isRecPlaying then
    stopRecPlayback(false)
    return
  end

  if isPlaying or isBuffering then
    stopRadio(true)
  end

  local durSec = 0
  local ok, err = pcall(function()
    local MediaPlayer = java.import('android.media.MediaPlayer')
    local mp = java.new(MediaPlayer)
    mp:setAudioStreamType(3)

    local onComplete = java.proxy('android.media.MediaPlayer$OnCompletionListener', {
      onCompletion = function(...)
        stopRecPlayback(true)
        pcall(sf.speak, 'Playback finished', { interrupt = true })
      end,
    })

    local onError = java.proxy('android.media.MediaPlayer$OnErrorListener', {
      onError = function(...)
        stopRecPlayback(true)
        pcall(sf.speak, 'Could not play recording', { interrupt = true })
        return true
      end,
    })

    recPlayProxies = { onComplete, onError }
    mp:setOnCompletionListener(onComplete)
    mp:setOnErrorListener(onError)
    mp:setDataSource(filePath)
    mp:prepare()
    durSec = math.floor((toLuaNum(mp:getDuration()) or 0) / 1000)
    mp:start()
    recPlayer = mp
    isRecPlaying = true
  end)

  if ok then
    if postRecWindow and not postRecWindow.closed then
      pcall(function() postRecWindow:set('btn_rec_play', { label = 'Stop Playback' }) end)
    end
    sf.speak('Playing ' .. (fileName or 'recording') .. ', ' .. tostring(durSec) .. ' seconds', { interrupt = true })
  else
    stopRecPlayback(true)
    reportError('play recording', err)
  end
end

-- Share a local audio file via Android share sheet
local function shareRecordedFile(filePath)
  local ok, err = pcall(function()
    local ActivityThread = java.import('android.app.ActivityThread')
    local Intent = java.import('android.content.Intent')
    local Uri = java.import('android.net.Uri')
    local File = java.import('java.io.File')
    local StrictMode = java.import('android.os.StrictMode')
    local VmPolicyBuilder = java.import('android.os.StrictMode$VmPolicy$Builder')

    local ctx = ActivityThread:currentApplication()
    local fileObj = java.new(File, filePath)

    pcall(function()
      StrictMode:setVmPolicy(java.new(VmPolicyBuilder):build())
    end)

    local lower = filePath:lower()
    local mime = 'audio/mp4'
    if lower:find('%.mp3$') then
      mime = 'audio/mpeg'
    elseif lower:find('%.aac$') then
      mime = 'audio/aac'
    end

    local uri = Uri:fromFile(fileObj)
    local shareIntent = java.new(Intent, 'android.intent.action.SEND')
    shareIntent:setType(mime)
    shareIntent:putExtra('android.intent.extra.STREAM', uri)
    shareIntent:addFlags(1)

    local chooser = Intent:createChooser(shareIntent, 'Share Recording')
    chooser:addFlags(268435456)
    ctx:startActivity(chooser)
  end)

  if ok then
    sf.speak('Opening share menu', { interrupt = true })
  else
    reportError('share recording', err)
  end
end

-- Get writable recordings folder
local function getRecordingsDirPath()
  local File = java.import('java.io.File')
  local candidates = { '/storage/emulated/0/Download/KTS_TV_Radio' }
  pcall(function()
    local ActivityThread = java.import('android.app.ActivityThread')
    local ctx = ActivityThread:currentApplication()
    local extDir = ctx:getExternalFilesDir('Music')
    if extDir then
      table.insert(candidates, tostring(extDir:getAbsolutePath()) .. '/KTS_TV_Radio')
    end
  end)

  for _, dirPath in ipairs(candidates) do
    local ok = pcall(function()
      local dir = java.new(File, dirPath)
      if not dir:exists() then dir:mkdirs() end
      local testFile = java.new(File, dir, '.write_test')
      local FileOutputStream = java.import('java.io.FileOutputStream')
      local fos = java.new(FileOutputStream, testFile)
      fos:close()
      testFile:delete()
    end)
    if ok then return dirPath end
  end
  return nil
end

-- Open the Recording Actions window (Play, Rename, Share, Delete)
local function openRecordingActionsWindow(filePath)
  if postRecWindow and not postRecWindow.closed then
    pcall(function() postRecWindow:close() end)
  end

  local File = java.import('java.io.File')
  local currentPath = filePath
  local fileObj = java.new(File, currentPath)
  local fileName = tostring(fileObj:getName())
  local fileSize = formatFileSize(fileObj:length())

  local formConfig = {
    title = 'Recording Saved',
    activity = true,
    items = {
      {
        type = 'label',
        id = 'rec_info',
        label = 'File: ' .. fileName .. ' (' .. fileSize .. ')',
      },
      {
        type = 'button',
        id = 'btn_rec_play',
        label = 'Play Recording',
        onClick = function()
          playRecordedFile(currentPath, fileName)
        end,
      },
      {
        type = 'button',
        id = 'btn_rec_rename',
        label = 'Rename',
        onClick = function()
          stopRecPlayback(true)
          local ext = fileName:match('(%.[^%.]+)$') or '.m4a'
          local baseName = fileName:sub(1, #fileName - #ext)
          local newName = sf.ui.prompt('Rename Recording', { value = baseName, hint = 'Enter new name' })
          if not newName or newName == '' then return end
          newName = newName:gsub('[^%w%s%-_]+', ''):gsub('^%s+', ''):gsub('%s+$', '')
          if newName == '' then
            sf.speak('Invalid file name', { interrupt = true })
            return
          end
          if not newName:lower():find(ext:lower():gsub('%.', '%%.') .. '$') then
            newName = newName .. ext
          end
          local ok, renamed = pcall(function()
            local oldF = java.new(File, currentPath)
            local newF = java.new(File, oldF:getParentFile(), newName)
            if oldF:renameTo(newF) then
              return tostring(newF:getAbsolutePath())
            end
            return nil
          end)
          if ok and renamed then
            currentPath = renamed
            fileName = newName
            if postRecWindow and not postRecWindow.closed then
              pcall(function()
                postRecWindow:set('rec_info', { label = 'File: ' .. fileName .. ' (' .. fileSize .. ')' })
              end)
            end
            sf.speak('Renamed to ' .. fileName, { interrupt = true })
          else
            sf.speak('Could not rename file', { interrupt = true })
          end
        end,
      },
      {
        type = 'button',
        id = 'btn_rec_share',
        label = 'Share',
        onClick = function()
          stopRecPlayback(true)
          shareRecordedFile(currentPath)
        end,
      },
      {
        type = 'button',
        id = 'btn_rec_delete',
        label = 'Delete',
        onClick = function()
          stopRecPlayback(true)
          local confirmed = sf.ui.confirm('Delete Recording', 'Delete ' .. fileName .. '?')
          if not confirmed then return end
          local ok = pcall(function()
            local f = java.new(File, currentPath)
            return f:delete()
          end)
          if ok then
            sf.speak('Deleted ' .. fileName, { interrupt = true })
            if postRecWindow and not postRecWindow.closed then
              pcall(function() postRecWindow:close() end)
            end
          else
            sf.speak('Could not delete file', { interrupt = true })
          end
        end,
      },
    },
  }

  local ok, win = pcall(sf.ui.window, formConfig)
  if ok and win then
    postRecWindow = win
  else
    formConfig.activity = false
    postRecWindow = sf.ui.window(formConfig)
  end
end

-- Browse all saved recordings (.m4a, .mp3, .aac)
local function openRecordingsListWindow()
  local dirPath = getRecordingsDirPath()
  if not dirPath then
    sf.speak('Recordings folder not found', { interrupt = true })
    return
  end

  local File = java.import('java.io.File')
  local filesList = {}
  pcall(function()
    local dir = java.new(File, dirPath)
    local arr = dir:listFiles()
    if arr then
      local n = #arr
      for i = 1, n do
        local f = arr[i]
        if f and f:isFile() then
          local name = tostring(f:getName())
          local lower = name:lower()
          if lower:find('%.m4a$') or lower:find('%.mp3$') or lower:find('%.aac$') then
            table.insert(filesList, {
              name = name,
              path = tostring(f:getAbsolutePath()),
              size = toLuaNum(f:length()) or 0,
              modified = toLuaNum(f:lastModified()) or 0,
            })
          end
        end
      end
    end
  end)

  table.sort(filesList, function(a, b)
    return (a.modified or 0) > (b.modified or 0)
  end)

  if #filesList == 0 then
    sf.speak('No recordings found yet', { interrupt = true })
    return
  end

  local rows = {}
  for i, f in ipairs(filesList) do
    table.insert(rows, {
      value = tostring(i),
      label = f.name .. ' (' .. formatFileSize(f.size) .. ')',
    })
  end

  local chosen = sf.ui.choose('Saved Recordings', rows)
  if chosen then
    local idx = tonumber(chosen)
    if idx and filesList[idx] then
      openRecordingActionsWindow(filesList[idx].path)
    end
  end
end

-- Resolve a relative URL against a base URL (strips query string from base first)
local function resolveUrl(baseUrl, rel)
  if not rel or rel == '' then return nil end
  if rel:lower():find('^https?://') then
    return rel
  end
  local cleanBase = baseUrl:gsub('%?.*$', '')
  if rel:sub(1, 1) == '/' then
    local origin = cleanBase:match('^(https?://[^/]+)')
    if origin then return origin .. rel end
  end
  local dir = cleanBase:match('^(https?://.*/)')
  if dir then return dir .. rel end
  return rel
end

-- Mark all segments currently in a playlist as seen (used on Start and after Pause/Resume)
local function markPlaylistSegmentsSeen(playlistText, baseUrl, seen, seenOrder)
  if not playlistText then return end
  for line in playlistText:gmatch('[^\r\n]+') do
    local t = line:gsub('^%s+', ''):gsub('%s+$', '')
    if t ~= '' and not t:find('^#') then
      local segUrl = resolveUrl(baseUrl, t)
      if segUrl and not seen[segUrl] then
        seen[segUrl] = true
        table.insert(seenOrder, segUrl)
        if #seenOrder > 150 then
          local old = table.remove(seenOrder, 1)
          seen[old] = nil
        end
      end
    end
  end
end

-- Fetch a URL via HttpURLConnection, following redirects and returning (finalUrl, bodyBytes)
local function httpGetWithFinalUrl(targetUrl, timeoutMs)
  local ok, finalUrl, b64 = pcall(function()
    local URL = java.import('java.net.URL')
    local ByteArrayOutputStream = java.import('java.io.ByteArrayOutputStream')
    local JBase64 = java.import('java.util.Base64')

    local currentUrl = targetUrl
    local conn = nil
    for _ = 1, 5 do
      conn = java.new(URL, currentUrl):openConnection()
      pcall(function() conn:setInstanceFollowRedirects(false) end)
      conn:setConnectTimeout(timeoutMs or 10000)
      conn:setReadTimeout(timeoutMs or 10000)
      conn:setRequestProperty('User-Agent', STREAM_UA)
      local code = toLuaNum(conn:getResponseCode()) or 200
      if code == 301 or code == 302 or code == 303 or code == 307 or code == 308 then
        local loc = conn:getHeaderField('Location')
        pcall(function() conn:disconnect() end)
        if not loc then error('Redirect without Location') end
        currentUrl = resolveUrl(currentUrl, tostring(loc))
      elseif code >= 200 and code < 300 then
        local ins = conn:getInputStream()
        local baos = java.new(ByteArrayOutputStream)
        ins:transferTo(baos)
        pcall(function() ins:close() end)
        local rawArr = baos:toByteArray()
        local encoder = JBase64:getEncoder()
        return currentUrl, tostring(encoder:encodeToString(rawArr))
      else
        error('HTTP ' .. tostring(code))
      end
    end
    error('Too many redirects')
  end)

  if not ok then
    lastError = 'http get: ' .. tostring(finalUrl)
    sf.log.error(lastError)
    return nil, nil
  end
  if type(b64) == 'string' and b64 ~= '' then
    recStage = 'decoding ' .. tostring(math.floor(#b64 / 1024)) .. 'KB base64'
    return finalUrl, base64Decode(b64)
  end
  return finalUrl, nil
end

-- Unwrap up to 3 levels of HLS master playlists (prefers audio-only #EXT-X-MEDIA if present)
local function resolveMediaPlaylistUrl(startUrl)
  local curUrl = startUrl
  for _ = 1, 3 do
    recStage = 'fetching playlist'
    local finalUrl, text = httpGetWithFinalUrl(curUrl, 10000)
    if not finalUrl or not text or text == '' then
      return nil, nil, lastError
    end

    local audioUri = text:match('#EXT%-X%-MEDIA:[^\r\n]*TYPE=AUDIO[^\r\n]*URI="([^"]+)"')
    if audioUri and audioUri ~= '' then
      curUrl = resolveUrl(finalUrl, audioUri)
    elseif text:find('#EXT%-X%-STREAM%-INF') then
      local bestUrl = nil
      local bestBw = math.huge
      local pendingBw = nil
      for line in text:gmatch('[^\r\n]+') do
        local t = line:gsub('^%s+', ''):gsub('%s+$', '')
        if t:find('^#EXT%-X%-STREAM%-INF') then
          pendingBw = tonumber(t:match('BANDWIDTH=(%d+)')) or 99999999
        elseif pendingBw and t ~= '' and not t:find('^#') then
          if pendingBw < bestBw then
            bestBw = pendingBw
            bestUrl = resolveUrl(finalUrl, t)
          end
          pendingBw = nil
        end
      end
      if bestUrl then
        curUrl = bestUrl
      else
        return finalUrl, text, nil
      end
    else
      return finalUrl, text, nil
    end
  end

  local finalUrl, text = httpGetWithFinalUrl(curUrl, 10000)
  if finalUrl and text then
    return finalUrl, text, nil
  end
  return nil, nil, lastError
end

-- Extract audio PES elementary stream (ADTS AAC) from an MPEG-TS segment in pure Lua
local function extractAdtsFromSegment(rawData)
  local len = #rawData
  if len < 16 then
    lastError = 'demux: segment too small (' .. tostring(len) .. ' bytes)'
    return nil
  end

  if rawData:byte(1) == 0x47 and (len < 189 or rawData:byte(189) == 0x47) then
    recStage = 'demuxing TS (' .. tostring(math.floor(len / 1024)) .. 'KB)'
    local audioPid = nil
    local chunks = {}
    local cCount = 0
    local pos = 1
    local pktCount = 0

    while pos + 187 <= len do
      if rawData:byte(pos) ~= 0x47 then
        local nextSync = rawData:find('\x47', pos + 1, true)
        if not nextSync then break end
        pos = nextSync
        if pos + 187 > len then break end
      end

      local b1 = rawData:byte(pos + 1)
      local b2 = rawData:byte(pos + 2)
      local b3 = rawData:byte(pos + 3)
      local pusi = (b1 & 0x40) ~= 0
      local pid = ((b1 & 0x1F) << 8) | b2
      local afc = (b3 >> 4) & 0x03

      if afc == 1 or afc == 3 then
        local payloadStart = pos + 4
        if afc == 3 then
          local adaptLen = rawData:byte(pos + 4) or 0
          payloadStart = pos + 5 + adaptLen
        end
        local pktEnd = pos + 187

        if payloadStart <= pktEnd then
          if pusi and (payloadStart + 8 <= pktEnd) then
            local p0, p1, p2, streamId = rawData:byte(payloadStart, payloadStart + 3)
            if p0 == 0x00 and p1 == 0x00 and p2 == 0x01 and streamId >= 0xC0 and streamId <= 0xDF then
              audioPid = pid
              local pesHdrLen = rawData:byte(payloadStart + 8) or 0
              local esStart = payloadStart + 9 + pesHdrLen
              if esStart <= pktEnd then
                cCount = cCount + 1
                chunks[cCount] = rawData:sub(esStart, pktEnd)
              end
            end
          elseif audioPid and pid == audioPid then
            cCount = cCount + 1
            chunks[cCount] = rawData:sub(payloadStart, pktEnd)
          end
        end
      end

      pos = pos + 188
      pktCount = pktCount + 1
      if pktCount >= 300 then
        pktCount = 0
        sf.sleep(1)
      end
    end

    if cCount > 0 then
      return table.concat(chunks)
    end
    lastError = 'demux TS: no audio PES found in ' .. tostring(len) .. ' bytes'
    return nil
  end

  return rawData
end

-- Build a clean MP4/M4A MediaFormat from ADTS header parameters
local function buildAacFormatFromAdts(profile, freqIdx, channels)
  local MediaFormat = java.import('android.media.MediaFormat')
  local ByteBuffer = java.import('java.nio.ByteBuffer')

  local sampleRate = ADTS_SAMPLE_RATES[freqIdx] or 48000
  local ch = (channels and channels > 0) and channels or 2
  local objType = (profile or 1) + 1

  local fmt = MediaFormat:createAudioFormat('audio/mp4a-latm', sampleRate, ch)
  fmt:setInteger('bitrate', 64000)

  local b0 = (objType << 3) | (freqIdx >> 1)
  local b1 = ((freqIdx & 1) << 7) | (ch << 3)
  if b0 >= 128 then b0 = b0 - 256 end
  if b1 >= 128 then b1 = b1 - 256 end

  local csdBuf = ByteBuffer:allocate(2)
  csdBuf:put(0, b0)
  csdBuf:put(1, b1)
  csdBuf:position(0)
  csdBuf:limit(2)
  fmt:setByteBuffer('csd-0', csdBuf)

  return fmt, sampleRate
end

-- Close and release active MediaMuxer or FileOutputStream safely (idempotent)
local function finalizeActiveRecorder()
  local mx = recActiveMuxer
  local started = recActiveMuxerStarted
  recActiveMuxer = nil
  recActiveMuxerStarted = false

  if mx then
    if started then
      pcall(function() mx:stop() end)
    end
    pcall(function() mx:release() end)
  end

  local fos = recActiveOutStream
  recActiveOutStream = nil
  if fos then
    pcall(function() fos:flush() end)
    pcall(function() fos:close() end)
  end
end

-- Stop recording immediately (never gets stuck) and open Recording Saved window
local function stopRecording(silent)
  if not isRecording and not recWorkerActive and not recActiveMuxer and not recActiveOutStream then
    if not silent then
      sf.speak('Not recording', { interrupt = true })
    end
    return
  end

  recStopRequested = true
  recToken = recToken + 1
  isRecording = false
  isRecPaused = false
  recNeedsResync = false
  updateStatusUI()

  local waited = 0
  while recWorkerActive and waited < 1500 do
    sf.sleep(100)
    waited = waited + 100
  end

  local outPath = recActiveOutPath
  local frames = recActiveFrames
  local bytes = recBytesWritten
  local hadAudio = recActiveMuxerStarted or (frames > 0) or (bytes > 1024)
  finalizeActiveRecorder()
  recActiveOutPath = nil
  recActiveFrames = 0

  updateStatusUI()

  if not silent then
    local File = java.import('java.io.File')
    local fileExists = false
    local fileLen = 0
    if outPath then
      pcall(function()
        local f = java.new(File, outPath)
        fileExists = f:exists()
        fileLen = toLuaNum(f:length()) or 0
      end)
    end

    if outPath and hadAudio and fileExists and fileLen > 1024 then
      local fSize = formatFileSize(fileLen)
      if recIsDirectStream then
        sf.speak('Recording saved, ' .. fSize, { interrupt = true })
      else
        local dur = formatDuration(recDurationUs / 1000000)
        sf.speak('Recording saved, ' .. dur .. ', ' .. fSize, { interrupt = true })
      end
      openRecordingActionsWindow(outPath)
    else
      if outPath then
        pcall(function() java.new(File, outPath):delete() end)
      end
      if lastError == 'No errors yet.' then
        lastError = 'Stopped at stage: ' .. tostring(recStage)
      end
      sf.speak('Recording stopped. No audio was captured. ' .. tostring(lastError):sub(1, 100), { interrupt = true })
    end
  end
end

-- Pause or resume active recording (marks resync so paused audio is skipped on resume)
local function togglePauseResumeRecording()
  if not isRecording then
    sf.speak('Not recording', { interrupt = true })
    return
  end
  isRecPaused = not isRecPaused
  if isRecPaused then
    recNeedsResync = true
    updateStatusUI()
    sf.speak('Recording paused', { interrupt = true })
  else
    updateStatusUI()
    sf.speak('Recording resumed', { interrupt = true })
  end
end

-- Record a continuous HTTP audio stream (Icecast/Shoutcast MP3 or AAC) directly
local function runDirectStreamRecorder(station, dirPath, safeName, stamp, myRecToken)
  local URL = java.import('java.net.URL')
  local FileOutputStream = java.import('java.io.FileOutputStream')
  local ByteBuffer = java.import('java.nio.ByteBuffer')

  recStage = 'connecting direct stream'
  local currentUrl = station.url
  local conn = nil
  local code = 0

  for _ = 1, 5 do
    conn = java.new(URL, currentUrl):openConnection()
    pcall(function() conn:setInstanceFollowRedirects(false) end)
    conn:setConnectTimeout(10000)
    conn:setReadTimeout(10000)
    conn:setRequestProperty('User-Agent', 'KTSTVRadio/2.9')
    conn:setRequestProperty('Icy-MetaData', '0')
    code = toLuaNum(conn:getResponseCode()) or 200
    if code == 301 or code == 302 or code == 303 or code == 307 or code == 308 then
      local loc = conn:getHeaderField('Location')
      pcall(function() conn:disconnect() end)
      if not loc then error('Redirect without Location') end
      currentUrl = resolveUrl(currentUrl, tostring(loc))
    else
      break
    end
  end

  if code < 200 or code >= 300 then
    error('HTTP ' .. tostring(code))
  end

  local ctype = tostring(conn:getContentType() or ''):lower()
  local ext = 'mp3'
  if ctype:find('aac') or ctype:find('mp4') then
    ext = 'aac'
  end

  local outPath = dirPath .. '/' .. safeName .. '_' .. stamp .. '.' .. ext
  recActiveOutPath = outPath

  local ins = conn:getInputStream()
  local fos = java.new(FileOutputStream, outPath)
  recActiveOutStream = fos

  local buf = ByteBuffer:allocate(4096):array()
  local uiTick = 0
  recStage = 'recording direct stream'

  while not recStopRequested and myRecToken == recToken do
    local n = toLuaNum(ins:read(buf)) or -1
    if n < 0 then break end
    if n > 0 and not isRecPaused then
      fos:write(buf, 0, n)
      recBytesWritten = recBytesWritten + n
    end
    uiTick = uiTick + 1
    if uiTick >= 8 then
      uiTick = 0
      updateStatusUI()
      sf.sleep(1)
    end
  end

  pcall(function() ins:close() end)
  pcall(function() conn:disconnect() end)
end

-- Start audio recording for the current station (auto-selects HLS M4A or Direct MP3/AAC)
local function startRecording()
  if isRecording then
    sf.speak('Already recording ' .. tostring(recStationName or ''), { interrupt = true })
    return
  end

  local station = currentStation or sf.storage.get('last_station', nil)
  if not station or not station.url or station.url == '' then
    sf.speak('Play or select a station first before recording', { interrupt = true })
    return
  end

  local dirPath = getRecordingsDirPath()
  if not dirPath then
    reportError('start recording', 'No writable folder found')
    return
  end

  local safeName = (station.name or 'Station'):gsub('[^%w]+', '_'):gsub('^_+', ''):gsub('_+$', '')
  if safeName == '' then safeName = 'Station' end
  local stamp = os.date('%Y%m%d_%H%M%S')

  local isHls = station.url:lower():find('%.m3u8') ~= nil
    or station.lang == 'malayalam_news'
    or station.lang == 'air_malayalam'

  recToken = recToken + 1
  local myRecToken = recToken
  isRecording = true
  isRecPaused = false
  recNeedsResync = false
  recStopRequested = false
  recWorkerActive = true
  recDurationUs = 0
  recBytesWritten = 0
  recIsDirectStream = not isHls
  recStationName = station.name
  recActiveOutPath = isHls and (dirPath .. '/' .. safeName .. '_' .. stamp .. '.m4a') or nil
  recActiveFrames = 0
  recActiveMuxer = nil
  recActiveMuxerStarted = false
  recActiveOutStream = nil
  recStage = 'starting'
  lastError = 'No errors yet.'
  updateStatusUI()
  sf.speak('Recording audio for ' .. station.name, { interrupt = true })

  sf.run(function()
    local workerOk, workerErr = pcall(function()
      if not isHls then
        runDirectStreamRecorder(station, dirPath, safeName, stamp, myRecToken)
        return
      end

      local outPath = recActiveOutPath
      local MediaMuxer = java.import('android.media.MediaMuxer')
      local ByteBuffer = java.import('java.nio.ByteBuffer')
      local BufferInfo = java.import('android.media.MediaCodec$BufferInfo')
      local JBase64 = java.import('java.util.Base64')
      local b64Decoder = JBase64:getDecoder()

      local mediaUrl, initialText, pErr = resolveMediaPlaylistUrl(station.url)
      if recStopRequested or myRecToken ~= recToken then return end
      if not mediaUrl or not initialText then
        reportError('start recording', pErr or 'Could not open stream playlist')
        return
      end

      recStage = 'creating muxer'
      local muxer = java.new(MediaMuxer, outPath, 0) -- 0 = MUXER_OUTPUT_MPEG_4 (.m4a)
      recActiveMuxer = muxer

      local trackIndex = -1
      local frameDurUs = 21333
      local bufInfo = java.new(BufferInfo)

      local function writeAdtsStreamToMuxer(adtsData)
        recStage = 'writing ADTS frames'
        local len = #adtsData
        local pos = 1
        local stepCount = 0
        local writtenHere = 0

        while pos + 6 <= len and not recStopRequested and not isRecPaused and myRecToken == recToken do
          local b0, b1 = adtsData:byte(pos, pos + 1)
          if b0 == 0xFF and (b1 & 0xF6) == 0xF0 then
            local b2, b3, b4, b5 = adtsData:byte(pos + 2, pos + 5)
            local headerLen = ((b1 & 0x01) == 0) and 9 or 7
            local frameLen = ((b3 & 0x03) << 11) | (b4 << 3) | ((b5 & 0xE0) >> 5)

            if frameLen > headerLen and (pos + frameLen - 1) <= len then
              if not recActiveMuxerStarted then
                local profile = (b2 >> 6) & 0x03
                local freqIdx = (b2 >> 2) & 0x0F
                local channels = ((b2 & 0x01) << 2) | ((b3 >> 6) & 0x03)
                local fmt, sampleRate = buildAacFormatFromAdts(profile, freqIdx, channels)
                frameDurUs = math.floor((1024 * 1000000) / sampleRate)
                trackIndex = toLuaNum(muxer:addTrack(fmt)) or 0
                muxer:start()
                recActiveMuxerStarted = true
              end

              local rawAac = adtsData:sub(pos + headerLen, pos + frameLen - 1)
              local payloadLen = #rawAac
              if payloadLen > 0 then
                local b64Frame = base64Encode(rawAac)
                local jBytes = b64Decoder:decode(b64Frame)
                local frameBuf = ByteBuffer:wrap(jBytes)
                bufInfo:set(0, payloadLen, math.floor(recDurationUs), 1)
                muxer:writeSampleData(trackIndex, frameBuf, bufInfo)
                recDurationUs = recDurationUs + frameDurUs
                recActiveFrames = recActiveFrames + 1
                writtenHere = writtenHere + 1
              end

              pos = pos + frameLen
              stepCount = stepCount + 1
              if stepCount >= 25 then
                stepCount = 0
                sf.sleep(1)
              end
            else
              pos = pos + 1
            end
          else
            local nextSync = adtsData:find('\xFF', pos + 1, true)
            if not nextSync then break end
            pos = nextSync
          end
        end

        if writtenHere == 0 and recActiveFrames == 0 then
          lastError = 'adts scan: 0 frames in ' .. tostring(len) .. 'B (' .. previewBytes(adtsData) .. ')'
        end
      end

      local seen = {}
      local seenOrder = {}

      -- Skip all pre-existing past segments in the initial playlist so recording starts from NOW
      markPlaylistSegmentsSeen(initialText, mediaUrl, seen, seenOrder)

      local playlistText = nil
      local failCount = 0

      while not recStopRequested and myRecToken == recToken do
        if isRecPaused then
          recStage = 'paused'
          sf.sleep(300)
        else
          if recNeedsResync then
            recNeedsResync = false
            recStage = 'resyncing after pause'
            local syncUrl, syncText = httpGetWithFinalUrl(mediaUrl, 10000)
            if syncUrl and syncText then
              mediaUrl = syncUrl
              markPlaylistSegmentsSeen(syncText, mediaUrl, seen, seenOrder)
            end
            playlistText = nil
          end

          if playlistText then
            failCount = 0
            for line in playlistText:gmatch('[^\r\n]+') do
              if recStopRequested or isRecPaused or myRecToken ~= recToken then break end
              local t = line:gsub('^%s+', ''):gsub('%s+$', '')
              if t ~= '' and not t:find('^#') then
                local segUrl = resolveUrl(mediaUrl, t)
                if segUrl and not seen[segUrl] then
                  seen[segUrl] = true
                  table.insert(seenOrder, segUrl)
                  if #seenOrder > 150 then
                    local old = table.remove(seenOrder, 1)
                    seen[old] = nil
                  end
                  recStage = 'downloading segment'
                  local finalSegUrl, rawBytes = httpGetWithFinalUrl(segUrl, 10000)
                  if rawBytes and #rawBytes > 0 and not recStopRequested and not isRecPaused and myRecToken == recToken then
                    if rawBytes:sub(1, 7) == '#EXTM3U' then
                      mediaUrl = finalSegUrl or segUrl
                      markPlaylistSegmentsSeen(rawBytes, mediaUrl, seen, seenOrder)
                      playlistText = nil
                      break
                    else
                      local adtsData = extractAdtsFromSegment(rawBytes)
                      if adtsData and #adtsData > 7 then
                        local okWrite, wErr = pcall(writeAdtsStreamToMuxer, adtsData)
                        if not okWrite then
                          lastError = 'mux audio: ' .. tostring(wErr)
                          sf.log.error(lastError)
                        end
                        updateStatusUI()
                      end
                    end
                  end
                end
              end
            end
          end

          recStage = 'waiting for next segment'
          for _ = 1, 4 do
            if recStopRequested or isRecPaused or myRecToken ~= recToken then break end
            sf.sleep(300)
          end

          if not recStopRequested and not isRecPaused and myRecToken == recToken then
            recStage = 'refreshing playlist'
            local newUrl, newText = httpGetWithFinalUrl(mediaUrl, 10000)
            if newUrl and newText then
              mediaUrl = newUrl
              playlistText = newText
              failCount = 0
            else
              playlistText = nil
              failCount = failCount + 1
              if failCount >= 6 then
                lastError = 'recording stream: Lost connection'
                break
              end
            end
          end
        end
      end
    end)

    finalizeActiveRecorder()
    recWorkerActive = false

    if not workerOk then
      isRecording = false
      isRecPaused = false
      recNeedsResync = false
      updateStatusUI()
      reportError('recording worker', workerErr)
    elseif not recStopRequested and myRecToken == recToken then
      isRecording = false
      isRecPaused = false
      recNeedsResync = false
      updateStatusUI()
    end
  end)
end

-- Toggle recording start or stop
local function toggleRecording()
  if isRecording or recWorkerActive then
    stopRecording(false)
  else
    startRecording()
  end
end

-- Normalize stream URL to HTTPS for Android 16 compatibility
local function normalizeHttps(url)
  if type(url) ~= 'string' then return '' end
  url = url:gsub('^%s+', ''):gsub('%s+$', '')
  if url:lower():find('^http://') then
    url = 'https://' .. url:sub(8)
  end
  return url
end

-- Check if a Radio Browser stream is compatible with Android 16 MediaPlayer
local function isCompatibleRadioBrowserStream(item, streamUrl)
  local lowerUrl = streamUrl:lower()
  if not lowerUrl:find('^https://') then
    return false
  end
  if lowerUrl:find('%.pls') or lowerUrl:find('%.asx') then
    return false
  end
  local codec = tostring(item.codec or ''):upper()
  if codec ~= '' and not codec:find('MP3') and not codec:find('AAC') and not codec:find('UNKNOWN') then
    return false
  end
  return true
end

-- Priority rank for Sports TV channels
local function getSportsTvPriority(name)
  local lower = name:lower()
  if lower:find('dd sports') then return 1 end
  if lower:find('cricket') then return 2 end
  if lower:find('fifa') then return 3 end
  if lower:find('red bull') then return 4 end
  if lower:find('tennis') then return 5 end
  if lower:find('bein') then return 6 end
  if lower:find('sky sports') then return 7 end
  if lower:find('espn') then return 8 end
  if lower:find('sony') or lower:find('star sports') then return 9 end
  return 30
end

-- Fetch stable Sports Radio + Sports TV (Live Audio) channels
local function fetchSportsChannels()
  local radioStations = {}
  local tvStations = {}
  local seen = {}

  -- 1. Sports Radio stations from Radio Browser (Cricket & top Sports radio)
  local workingMirror = nil
  for _, base in ipairs(RADIO_BROWSER_MIRRORS) do
    local ok, res = pcall(sf.fetch, base .. '/json/stations/bytag/sports?limit=5&hidebroken=true', {
      timeout = 6000,
      headers = { ['User-Agent'] = 'KTSTVRadio/2.9' },
    })
    if ok and res and res.ok then
      workingMirror = base
      break
    end
  end

  if workingMirror then
    local tags = { 'cricket', 'sports' }
    for _, tag in ipairs(tags) do
      local url = workingMirror
        .. '/json/stations/bytag/'
        .. tag
        .. '?limit=30&order=clickcount&reverse=true&hidebroken=true'
      local ok, res = pcall(sf.fetch, url, {
        timeout = 8000,
        headers = { ['User-Agent'] = 'KTSTVRadio/2.9' },
      })
      if ok and res and res.ok then
        local jOk, data = pcall(function() return res:json() end)
        if jOk and type(data) == 'table' then
          for _, item in ipairs(data) do
            if #radioStations >= 15 then break end
            local streamUrl = item.url_resolved
            if (not streamUrl or streamUrl == '') then streamUrl = item.url end
            local name = tostring(item.name or ''):gsub('^%s+', ''):gsub('%s+$', ''):gsub('%s+', ' ')
            if name ~= '' and streamUrl and streamUrl ~= '' and not seen[streamUrl] then
              if isCompatibleRadioBrowserStream(item, streamUrl) then
                seen[streamUrl] = true
                table.insert(radioStations, {
                  name = name,
                  label = name .. ' (Sports Radio)',
                  url = streamUrl,
                  lang = 'sports_channels',
                })
              end
            end
          end
        end
      end
    end
  end

  -- 2. Sports TV channels (Live Audio) from iptv-org sports.m3u
  local okTv, resTv = pcall(sf.fetch, SPORTS_TV_M3U_URL, {
    timeout = 15000,
    headers = { ['User-Agent'] = 'KTSTVRadio/2.9' },
  })
  local body = (okTv and resTv and resTv.ok) and getResponseText(resTv) or nil
  if body then
    local pendingName = nil
    for line in body:gmatch('[^\r\n]+') do
      local trimmed = line:gsub('^%s+', ''):gsub('%s+$', '')
      if trimmed:find('^#EXTINF:') then
        local commaPos = trimmed:find(',')
        local rawName = commaPos and trimmed:sub(commaPos + 1) or ''
        pendingName = rawName
          :gsub('%s*%b()', '')
          :gsub('%s*%b[]', '')
          :gsub('^%s+', '')
          :gsub('%s+$', '')
          :gsub('%s+', ' ')
      elseif pendingName and trimmed ~= '' and not trimmed:find('^#') then
        local streamUrl = trimmed
        local lowerUrl = streamUrl:lower()
        if pendingName ~= '' and lowerUrl:find('^https://') and lowerUrl:find('%.m3u8') and not seen[streamUrl] then
          seen[streamUrl] = true
          table.insert(tvStations, {
            name = pendingName,
            label = pendingName .. ' (Sports TV Audio)',
            url = streamUrl,
            lang = 'sports_channels',
            priority = getSportsTvPriority(pendingName),
          })
        end
        pendingName = nil
      end
    end
  end

  table.sort(tvStations, function(a, b)
    if a.priority ~= b.priority then
      return a.priority < b.priority
    end
    return a.name:lower() < b.name:lower()
  end)

  local combined = {}
  for _, s in ipairs(radioStations) do
    table.insert(combined, s)
  end
  for i, s in ipairs(tvStations) do
    if i > 20 then break end
    s.priority = nil
    table.insert(combined, s)
  end

  if #combined > 0 then
    saveCachedStations('sports_channels', combined)
  end

  return combined
end

-- Fetch government-approved Malayalam Community Radios (curated direct links + Radio Browser API)
local function fetchMalayalamCommunityRadios()
  local stations = {}
  local seen = {}

  -- 1. Always add verified curated direct streams first (Radio Nellikka, Ente Radio)
  for _, s in ipairs(CURATED_COMMUNITY_RADIOS) do
    seen[s.url] = true
    table.insert(stations, {
      name = s.name,
      label = s.label,
      url = s.url,
      lang = 'malayalam_community',
      priority = s.priority,
    })
  end

  local workingMirror = nil
  for _, base in ipairs(RADIO_BROWSER_MIRRORS) do
    local ok, res = pcall(sf.fetch, base .. '/json/stations/byname/mattoli?limit=5&hidebroken=true', {
      timeout = 6000,
      headers = { ['User-Agent'] = 'KTSTVRadio/2.9' },
    })
    if ok and res and res.ok then
      workingMirror = base
      break
    end
  end

  if workingMirror then
    local function addCommunityCandidate(item, priority)
      local streamUrl = item.url_resolved
      if (not streamUrl or streamUrl == '') then
        streamUrl = item.url
      end
      local name = item.name or ''
      name = name:gsub('^%s+', ''):gsub('%s+$', ''):gsub('%s+', ' ')
      local lowerName = name:lower()

      -- Block unrelated non-community streams (e.g. SoundBox Hashnix) and avoid duplicating curated ones
      if lowerName:find('nellik')
        or lowerName:find('ente radio')
        or lowerName:find('soundbox')
        or lowerName:find('hashnix')
      then
        return false
      end

      if name == '' or not streamUrl or streamUrl == '' or seen[streamUrl] then
        return false
      end
      if not isCompatibleRadioBrowserStream(item, streamUrl) then
        return false
      end
      seen[streamUrl] = true
      local bitrate = tonumber(item.bitrate) or 0
      local codec = tostring(item.codec or ''):upper()
      local labelName = name
      if bitrate > 0 and codec ~= '' and codec ~= 'UNKNOWN' then
        labelName = name .. ' (' .. codec .. ' ' .. tostring(bitrate) .. 'k)'
      elseif bitrate > 0 then
        labelName = name .. ' (' .. tostring(bitrate) .. 'k)'
      end
      table.insert(stations, {
        name = name,
        label = labelName,
        url = streamUrl,
        lang = 'malayalam_community',
        priority = priority or 30,
      })
      return true
    end

    -- 2. Targeted search for other Kerala community radios
    for _, entry in ipairs(COMMUNITY_RADIO_QUERIES) do
      local url = workingMirror
        .. '/json/stations/byname/'
        .. entry.query
        .. '?limit=10&order=clickcount&reverse=true&hidebroken=true'

      local ok, res = pcall(sf.fetch, url, {
        timeout = 6000,
        headers = { ['User-Agent'] = 'KTSTVRadio/2.9' },
      })

      if ok and res and res.ok then
        local jOk, data = pcall(function() return res:json() end)
        if jOk and type(data) == 'table' then
          local addedForEntry = 0
          for _, item in ipairs(data) do
            local lowerName = tostring(item.name or ''):lower()
            local country = tostring(item.countrycode or ''):upper()
            local langs = tostring(item.language or ''):lower()
            local isIndianOrMl = (country == 'IN' or langs:find('malayalam'))
            if isIndianOrMl and lowerName:find(entry.match, 1, true) then
              if addCommunityCandidate(item, entry.priority) then
                addedForEntry = addedForEntry + 1
                if addedForEntry >= 2 then break end
              end
            end
          end
        end
      end
    end

    -- 3. Scan Indian Malayalam stations for any other Kerala community radios
    local okMl, resMl = pcall(sf.fetch, workingMirror .. '/json/stations/bylanguage/malayalam?limit=150&order=clickcount&reverse=true&hidebroken=true', {
      timeout = 8000,
      headers = { ['User-Agent'] = 'KTSTVRadio/2.9' },
    })
    if okMl and resMl and resMl.ok then
      local jOk, data = pcall(function() return resMl:json() end)
      if jOk and type(data) == 'table' then
        for _, item in ipairs(data) do
          local lowerName = tostring(item.name or ''):lower()
          local lowerTags = tostring(item.tags or ''):lower()
          local country = tostring(item.countrycode or ''):upper()
          local isComm = country == 'IN' and (
            lowerName:find('community')
            or lowerName:find('90%.0')
            or lowerName:find('90%.4')
            or lowerName:find('90%.8')
            or lowerName:find('91%.2')
            or lowerName:find('107%.8')
            or lowerName:find('89%.6')
            or (lowerTags:find('community') and lowerName:find('radio'))
          )
          if isComm then
            addCommunityCandidate(item, 25)
          end
        end
      end
    end
  end

  table.sort(stations, function(a, b)
    if a.priority ~= b.priority then
      return a.priority < b.priority
    end
    return a.name:lower() < b.name:lower()
  end)

  for _, s in ipairs(stations) do
    s.priority = nil
  end

  if #stations > 0 then
    saveCachedStations('malayalam_community', stations)
  end

  return stations
end

-- Priority rank for major Malayalam news channels
local function getNewsPriority(name)
  local lower = name:lower()
  if lower:find('asianet news') then return 1 end
  if lower:find('manorama news') then return 2 end
  if lower:find('mathrubhumi news') then return 3 end
  if lower:find('twentyfour') or lower:find('24 news') or lower:find('^24%s') or lower == '24' then return 4 end
  if lower:find('mediaone') or lower:find('media one') then return 5 end
  if lower:find('reporter') then return 6 end
  if lower:find('news18') or lower:find('news 18') then return 7 end
  if lower:find('kairali news') then return 8 end
  if lower:find('news malayalam') then return 9 end
  if lower:find('janam') then return 10 end
  if lower:find('kaumudy') then return 11 end
  if lower:find('kerala vision') or lower:find('keralavision') then return 12 end
  if lower:find('jaihind') then return 13 end
  if lower:find('jeevan') then return 14 end
  if lower:find('raj news') then return 15 end
  return 50
end

-- Fetch live Malayalam News channels from iptv-org M3U playlist (strictly news only)
local function fetchMalayalamNews()
  local ok, res = pcall(sf.fetch, MALAYALAM_NEWS_M3U_URL, {
    timeout = 15000,
    headers = { ['User-Agent'] = 'KTSTVRadio/2.9' },
  })

  local body = (ok and res and res.ok) and getResponseText(res) or nil
  local stations = {}
  local seen = {}

  if body then
    local pendingName = nil
    local pendingGroup = ''

    for line in body:gmatch('[^\r\n]+') do
      local trimmed = line:gsub('^%s+', ''):gsub('%s+$', '')
      if trimmed:find('^#EXTINF:') then
        local group = trimmed:match('group%-title="([^"]*)"') or ''
        local commaPos = trimmed:find(',')
        local rawName = commaPos and trimmed:sub(commaPos + 1) or ''
        local cleanName = rawName
          :gsub('%s*%b()', '')
          :gsub('%s*%b[]', '')
          :gsub('^%s+', '')
          :gsub('%s+$', '')
          :gsub('%s+', ' ')
        pendingName = cleanName
        pendingGroup = group:lower()
      elseif pendingName and trimmed ~= '' and not trimmed:find('^#') then
        local streamUrl = trimmed
        local lowerUrl = streamUrl:lower()
        local lowerName = pendingName:lower()

        -- Strictly exclude entertainment / non-news channels (including Kerala Vision entertainment)
        local isExcluded = lowerName:find('movies')
          or lowerName:find('plus')
          or lowerName:find('music')
          or lowerName:find('mazhavil')
          or lowerName:find('comedy')
          or lowerName:find('cinema')
          or lowerName:find('surya')
          or lowerName:find('flowers')
          or lowerName:find('amrita')
          or lowerName:find('kochu')
          or lowerName:find('safari')
          or lowerName:find('kappa')
          or lowerName:find('shalom')
          or lowerName:find('goodness')
          or lowerName:find('harvest')
          or lowerName:find('powervision')
          or lowerName:find('victers')
          or lowerName:find('darshana')
          or lowerName:find('kairali we')
          or lowerName:find('kairali tv')
          or lowerName:find('we tv')
          or lowerName:find('middle east')
          or (lowerName:find('asianet') and not lowerName:find('news'))
          or (lowerName:find('kairali') and not lowerName:find('news'))
          or (lowerName:find('manorama') and not lowerName:find('news'))
          or (lowerName:find('mathrubhumi') and not lowerName:find('news'))
          or ((lowerName:find('kerala vision') or lowerName:find('keralavision')) and not lowerName:find('news'))

        local isNews = pendingGroup:find('news')
          or lowerName:find('news')
          or lowerName:find('twentyfour')
          or lowerName:find('^24%s')
          or lowerName == '24'
          or lowerName:find('mediaone')
          or lowerName:find('media one')
          or lowerName:find('reporter')
          or lowerName:find('janam')
          or lowerName:find('jaihind')
          or lowerName:find('kaumudy')
          or lowerName:find('jeevan')

        if isNews and not isExcluded and lowerUrl:find('^https://') and not seen[streamUrl] then
          seen[streamUrl] = true
          table.insert(stations, {
            name = pendingName,
            label = pendingName .. ' (Live Audio)',
            url = streamUrl,
            lang = 'malayalam_news',
            priority = getNewsPriority(pendingName),
          })
        end

        pendingName = nil
        pendingGroup = ''
      end
    end
  end

  table.sort(stations, function(a, b)
    if a.priority ~= b.priority then
      return a.priority < b.priority
    end
    return a.name:lower() < b.name:lower()
  end)

  for _, s in ipairs(stations) do
    s.priority = nil
  end

  if #stations == 0 then
    for _, s in ipairs(MALAYALAM_NEWS_FALLBACK) do
      table.insert(stations, s)
    end
  else
    saveCachedStations('malayalam_news', stations)
  end

  return stations
end

-- Extract field flexibly from Akashvani JSON entry
local function extractAirEntry(item)
  if type(item) ~= 'table' then return nil end
  local name = item.name or item.channel_name or item.channelName or item.title or item.station_name or item['Channel Name']
  local url = item.stream_url or item.streamUrl or item.url or item.stream or item['Stream URL']
  local state = item.state or item.State or ''
  local langsRaw = item.languages or item.language or item.Languages or item.Language or ''

  if not name or not url then return nil end
  name = tostring(name):gsub('^%s+', ''):gsub('%s+$', ''):gsub('%s+', ' ')
  url = normalizeHttps(tostring(url))
  if name == '' or url == '' or not url:lower():find('^https://') then return nil end

  local langsStr = ''
  if type(langsRaw) == 'table' then
    local parts = {}
    for _, v in ipairs(langsRaw) do
      table.insert(parts, tostring(v))
    end
    langsStr = table.concat(parts, ', ')
  else
    langsStr = tostring(langsRaw)
  end

  return {
    name = name,
    url = url,
    state = tostring(state):lower(),
    langs = langsStr:lower(),
  }
end

-- Fetch daily updated AIR Malayalam stations from codito/akashvani
local function fetchAirMalayalam()
  local ok, res = pcall(sf.fetch, AKASHVANI_JSON_URL, {
    timeout = 15000,
    headers = { ['User-Agent'] = 'KTSTVRadio/2.9' },
  })

  local rawList = nil
  if ok and res and res.ok then
    local jOk, data = pcall(function() return res:json() end)
    if jOk and type(data) == 'table' then
      if #data > 0 then
        rawList = data
      elseif type(data.stations) == 'table' then
        rawList = data.stations
      elseif type(data.channels) == 'table' then
        rawList = data.channels
      end
    end
  end

  local stations = {}
  local seen = {}

  if rawList then
    for _, item in ipairs(rawList) do
      local entry = extractAirEntry(item)
      if entry and not seen[entry.url] then
        local lowerName = entry.name:lower()
        local isKerala = entry.state:find('kerala')
          or entry.state:find('lakshadweep')
          or entry.langs:find('malayalam')
          or lowerName:find('kochi')
          or lowerName:find('kozhikode')
          or lowerName:find('thrissur')
          or lowerName:find('kannur')
          or lowerName:find('manjeri')
          or lowerName:find('thiruvananthapuram')
          or lowerName:find('ananthapuri')
          or lowerName:find('devikulam')
          or lowerName:find('malayalam')
        if isKerala and not lowerName:find('raagam') then
          seen[entry.url] = true
          table.insert(stations, {
            name = entry.name,
            label = entry.name,
            url = entry.url,
            lang = 'air_malayalam',
          })
        end
      end
    end
  end

  if #stations == 0 then
    for _, s in ipairs(AIR_MALAYALAM_FALLBACK) do
      table.insert(stations, s)
    end
  else
    saveCachedStations('air_malayalam', stations)
  end

  return stations
end

-- Fetch stations for the selected category
local function fetchStations(cat)
  if cat == 'malayalam_news' then
    return fetchMalayalamNews()
  elseif cat == 'malayalam_community' then
    return fetchMalayalamCommunityRadios()
  elseif cat == 'sports_channels' then
    return fetchSportsChannels()
  else
    return fetchAirMalayalam()
  end
end

-- Build UI rows from station list (with [Fav] marker)
local function buildStationRows(list)
  local rows = {}
  for i, s in ipairs(list) do
    local tag = isFavorite(s.url) and ' [Fav]' or ''
    table.insert(rows, {
      value = tostring(i),
      label = (s.label or s.name) .. tag,
    })
  end
  return rows
end

-- Load stations into the UI window
local function loadCategory(cat, forceRefresh)
  currentCat = cat
  sf.storage.set('last_cat', cat)
  local catLabel = getCategoryLabel(cat)

  if mainWindow and not mainWindow.closed then
    pcall(function()
      mainWindow:set('stations_heading', { label = catLabel .. ' - Stations' })
    end)
  end

  if cat == 'favorites' then
    currentList = getFavorites()
    if mainWindow and not mainWindow.closed then
      mainWindow:set('station_list', {
        items = buildStationRows(currentList),
        empty = 'No favorite channels yet. Use Actions menu on any channel to add one.',
      })
    end
    return
  end

  if not forceRefresh then
    local cached = getCachedStations(cat)
    if cached then
      currentList = cached
      if mainWindow and not mainWindow.closed then
        mainWindow:set('station_list', {
          items = buildStationRows(currentList),
          empty = 'No stations found.',
        })
      end
      return
    end
  end

  if mainWindow and not mainWindow.closed then
    mainWindow:set('station_list', {
      items = {},
      empty = 'Loading ' .. catLabel .. ' stations...',
    })
  end
  sf.speak('Loading ' .. catLabel .. ' stations', { interrupt = true })

  local fetched = fetchStations(cat)
  if currentCat ~= cat then return end

  if #fetched > 0 then
    currentList = fetched
    sf.speak('Loaded ' .. tostring(#fetched) .. ' ' .. catLabel .. ' stations', { interrupt = true })
  else
    local cached = getCachedStations(cat)
    currentList = cached or {}
    sf.speak('Could not refresh stations. Check your internet connection.', { interrupt = true })
  end

  if mainWindow and not mainWindow.closed then
    mainWindow:set('station_list', {
      items = buildStationRows(currentList),
      empty = 'No stations found. Tap Refresh Stations to try again.',
    })
  end
end

-- Switch to next or previous station
local function switchStation(step)
  if #currentList == 0 then
    if currentCat == 'favorites' then
      currentList = getFavorites()
    else
      local cached = getCachedStations(currentCat)
      if cached then
        currentList = cached
      else
        sf.speak('Loading ' .. getCategoryLabel(currentCat) .. ' stations', { interrupt = true })
        currentList = fetchStations(currentCat)
      end
    end
  end

  if #currentList == 0 then
    sf.speak('No stations available for ' .. getCategoryLabel(currentCat), { interrupt = true })
    return
  end

  local nextIdx = currentIndex + step
  if nextIdx < 1 then nextIdx = #currentList end
  if nextIdx > #currentList then nextIdx = 1 end
  playStation(currentList[nextIdx], nextIdx)
end

-- Cycle through all categories
local function cycleCategory()
  local nextIdx = 1
  for i, entry in ipairs(CATEGORIES) do
    if entry.value == currentCat then
      nextIdx = i + 1
      if nextIdx > #CATEGORIES then nextIdx = 1 end
      break
    end
  end
  local nextCat = CATEGORIES[nextIdx].value
  currentIndex = 0
  currentList = {}
  sf.speak('Category set to ' .. getCategoryLabel(nextCat), { interrupt = true })
  loadCategory(nextCat, false)
  if mainWindow and not mainWindow.closed then
    pcall(function() mainWindow:set('cat_select', { value = nextCat }) end)
  end
end

-- Open the main KTS TV Radio window (Channels at top, Category in middle, Controls at bottom)
local function openMainWindow()
  if mainWindow and not mainWindow.closed then
    pcall(function() mainWindow:close() end)
  end

  local statusText = 'Stopped'
  if isBuffering and currentStation then
    statusText = 'Buffering: ' .. currentStation.name
  elseif isPlaying and currentStation then
    statusText = 'Playing: ' .. currentStation.name
  end
  if isRecording then
    local recState = isRecPaused and 'Rec Paused' or 'Recording'
    local progress = recIsDirectStream
      and formatFileSize(recBytesWritten)
      or formatDuration(recDurationUs / 1000000)
    statusText = statusText .. ' | ' .. recState .. ' (' .. progress .. ')'
  end

  local formConfig = {
    title = 'KTS TV Radio',
    activity = true,
    items = {
      -- 1. Active Category Channels List at Top
      {
        type = 'heading',
        id = 'stations_heading',
        label = getCategoryLabel(currentCat) .. ' - Stations',
      },
      {
        type = 'items',
        id = 'station_list',
        items = {},
        empty = 'Loading stations...',
        actions = { 'Play', 'Toggle Favorite' },
        onSelect = function(val)
          local idx = tonumber(val)
          if idx and currentList[idx] then
            playStation(currentList[idx], idx)
          end
        end,
        onAction = function(action, val)
          local idx = tonumber(val)
          local station = idx and currentList[idx]
          if not station then return end
          if action == 'Play' then
            playStation(station, idx)
          elseif action == 'Toggle Favorite' then
            toggleFavorite(station)
            if currentCat == 'favorites' then
              loadCategory('favorites', false)
            elseif mainWindow and not mainWindow.closed then
              mainWindow:set('station_list', { items = buildStationRows(currentList) })
            end
          end
        end,
      },
      -- 2. Category Selector Below Channels List
      {
        type = 'list',
        id = 'cat_select',
        label = 'Category',
        items = CATEGORIES,
        value = currentCat,
        onChange = function(val)
          loadCategory(val, false)
        end,
      },
      -- 3. Playback and Recording Controls at Bottom (Previous -> Play/Stop -> Next -> Record)
      {
        type = 'label',
        id = 'status',
        label = 'Status: ' .. statusText,
      },
      {
        type = 'button',
        id = 'btn_prev',
        label = 'Previous Station',
        onClick = function()
          switchStation(-1)
        end,
      },
      {
        type = 'button',
        id = 'btn_play_stop',
        label = (isPlaying or isBuffering) and 'Stop' or 'Play Last Station',
        onClick = function()
          if isPlaying or isBuffering then
            stopRadio(false)
          else
            local last = currentStation or sf.storage.get('last_station', nil)
            if last then
              playStation(last, currentIndex)
            else
              sf.speak('Select a station from the list above', { interrupt = true })
            end
          end
        end,
      },
      {
        type = 'button',
        id = 'btn_next',
        label = 'Next Station',
        onClick = function()
          switchStation(1)
        end,
      },
      {
        type = 'button',
        id = 'btn_record',
        label = isRecording and 'Stop Recording' or 'Start Recording',
        onClick = function()
          toggleRecording()
        end,
      },
      {
        type = 'button',
        id = 'btn_rec_pause',
        label = isRecPaused and 'Resume Recording' or 'Pause Recording',
        onClick = function()
          togglePauseResumeRecording()
        end,
      },
      {
        type = 'button',
        id = 'btn_recordings',
        label = 'Recordings',
        onClick = function()
          openRecordingsListWindow()
        end,
      },
      {
        type = 'button',
        id = 'btn_refresh',
        label = 'Refresh Stations',
        onClick = function()
          if currentCat == 'favorites' then
            loadCategory('favorites', false)
            sf.speak('Favorites updated', { interrupt = true })
          else
            loadCategory(currentCat, true)
          end
        end,
      },
      {
        type = 'button',
        id = 'btn_last_error',
        label = 'Show Last Error',
        onClick = function()
          sf.ui.text('Last Error', lastError)
        end,
      },
    },
  }

  local ok, win = pcall(sf.ui.window, formConfig)
  if ok and win then
    mainWindow = win
  else
    formConfig.activity = false
    mainWindow = sf.ui.window(formConfig)
  end

  loadCategory(currentCat, false)
end

-- Toggle play or stop
local function togglePlayStop()
  if isPlaying or isBuffering then
    stopRadio(false)
  else
    local last = currentStation or sf.storage.get('last_station', nil)
    if last then
      playStation(last, currentIndex)
    else
      sf.speak('No last station. Opening KTS TV Radio.', { interrupt = true })
      openMainWindow()
    end
  end
end

-- Clean up any leftover player when script loads fresh
killGlobalPlayer()

-- Reading Control with actions (API Version 8+)
sf.onReadingControl('tv_radio_controls', function()
  local playTitle = (isPlaying or isBuffering) and 'Stop' or 'Play Last Station'
  local recTitle = isRecording and 'Stop Recording' or 'Start Recording'
  local pauseTitle = isRecPaused and 'Resume Recording' or 'Pause Recording'
  return {
    {
      title = 'Open KTS TV Radio',
      run = function()
        openMainWindow()
      end,
    },
    {
      title = playTitle,
      run = function()
        togglePlayStop()
      end,
    },
    {
      title = recTitle,
      run = function()
        toggleRecording()
      end,
    },
    {
      title = pauseTitle,
      run = function()
        togglePauseResumeRecording()
      end,
    },
    {
      title = 'Next Station',
      run = function()
        switchStation(1)
      end,
    },
    {
      title = 'Previous Station',
      run = function()
        switchStation(-1)
      end,
    },
    {
      title = 'Switch Category (' .. getCategoryLabel(currentCat) .. ')',
      run = function()
        cycleCategory()
      end,
    },
    {
      title = 'Now Playing',
      run = function()
        local recNote = ''
        if isRecording then
          recNote = isRecPaused and ' (Recording Paused)' or ' (Recording)'
        end
        if isBuffering and currentStation then
          sf.speak('Buffering ' .. currentStation.name .. recNote, { interrupt = true })
        elseif isPlaying and currentStation then
          sf.speak('Playing ' .. currentStation.name .. recNote, { interrupt = true })
        elseif currentStation then
          sf.speak('Stopped. Last station ' .. currentStation.name .. recNote, { interrupt = true })
        else
          sf.speak('KTS TV Radio is stopped' .. recNote, { interrupt = true })
        end
      end,
    },
  }
end)

-- Command handlers
sf.onCommand('open_tv_radio', function()
  openMainWindow()
end)

sf.onCommand('toggle_tv_radio', function()
  togglePlayStop()
end)

sf.onCommand('toggle_record', function()
  toggleRecording()
end)

sf.onCommand('pause_resume_record', function()
  togglePauseResumeRecording()
end)

sf.onCommand('next_station', function()
  switchStation(1)
end)

sf.onCommand('prev_station', function()
  switchStation(-1)
end)
