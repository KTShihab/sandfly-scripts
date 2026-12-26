local manifest = {
  id = 'shihabudheen.kts-tv-radio',
  name = 'KTS TV Radio',
  author = 'Shihabudheen K.T',
  version = '1.1',
  minApiVersion = 8,
  testedApiVersion = 8,
  keepLoaded = true,
  description = 'Smooth live audio player for Malayalam News TV channels and AIR Malayalam (Akashvani) stations with call/audio focus handling and reading controls.',
  permissions = { 'speech', 'input', 'network', 'dialogs', 'java' },
  commands = {
    { id = 'open_tv_radio', title = 'Open KTS TV Radio', menu = true },
    { id = 'toggle_tv_radio', title = 'KTS TV Radio: Play or Stop' },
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

-- Process-wide key to track MediaPlayer even if SandFly reloads the script
local GLOBAL_PLAYER_KEY = 'kts_tv_radio_active_mp'

local CATEGORIES = {
  { value = 'malayalam_news', label = 'Malayalam News' },
  { value = 'air_malayalam', label = 'AIR Malayalam' },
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

-- Storage cache helpers
local function getCachedStations(cat)
  local cached = sf.storage.get('cache_v1_' .. cat, nil)
  if type(cached) == 'table' and #cached > 0 then
    return cached
  end
  return nil
end

local function saveCachedStations(cat, list)
  sf.storage.set('cache_v1_' .. cat, list)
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
  pcall(function()
    mainWindow:set('status', { label = 'Status: ' .. statusText })
    mainWindow:set('btn_play_stop', {
      label = (isPlaying or isBuffering) and 'Stop' or 'Play Last Station',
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

-- Stop playback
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
        local focusChange = tonumber(args[#args])
        -- -1 = AUDIOFOCUS_LOSS, -2 = AUDIOFOCUS_LOSS_TRANSIENT (phone call / other media)
        if focusChange == -1 or focusChange == -2 then
          stopRadio(true)
        end
      end,
    })
    activeFocusListener = focusListener
    -- 3 = STREAM_MUSIC, 1 = AUDIOFOCUS_GAIN
    am:requestAudioFocus(focusListener, 3, 1)
  end)
end

-- Start streaming a station smoothly using prepareAsync
local function playStation(station, index)
  if not station or not station.url or station.url == '' then
    sf.speak('Invalid station URL', { interrupt = true })
    return
  end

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

  -- Step 1: Create MediaPlayer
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

  -- Step 2: Set music audio stream (3 = AudioManager.STREAM_MUSIC)
  pcall(function()
    mp:setAudioStreamType(3)
  end)

  -- Step 3: Attach listeners (use closure mp directly)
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

  -- Step 4: Set data source, register globally, and prepareAsync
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

-- Normalize stream URL to HTTPS for Android 16 compatibility
local function normalizeHttps(url)
  if type(url) ~= 'string' then return '' end
  url = url:gsub('^%s+', ''):gsub('%s+$', '')
  if url:lower():find('^http://') then
    url = 'https://' .. url:sub(8)
  end
  return url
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
  if lower:find('jaihind') then return 11 end
  if lower:find('jeevan') then return 12 end
  return 50
end

-- Fetch live Malayalam News channels from iptv-org M3U playlist
local function fetchMalayalamNews()
  local ok, res = pcall(sf.fetch, MALAYALAM_NEWS_M3U_URL, {
    timeout = 15000,
    headers = { ['User-Agent'] = 'KTSTVRadio/1.1' },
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

        local isNews = pendingGroup:find('news')
          or lowerName:find('news')
          or lowerName:find('asianet')
          or lowerName:find('manorama')
          or lowerName:find('mathrubhumi')
          or lowerName:find('twentyfour')
          or lowerName:find('24')
          or lowerName:find('mediaone')
          or lowerName:find('media one')
          or lowerName:find('reporter')
          or lowerName:find('kairali')
          or lowerName:find('janam')
          or lowerName:find('jaihind')

        local isEntertainment = lowerName:find('movies')
          or lowerName:find('plus')
          or lowerName:find('music')
          or lowerName:find('mazhavil')
          or lowerName:find('comedy')
          or lowerName:find('cinema')
          or lowerName:find('surya')
          or lowerName:find('flowers')

        if isNews and not isEntertainment and lowerUrl:find('^https://') and not seen[streamUrl] then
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
    headers = { ['User-Agent'] = 'KTSTVRadio/1.1' },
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
  else
    return fetchAirMalayalam()
  end
end

-- Build UI rows from station list
local function buildStationRows(list)
  local rows = {}
  for i, s in ipairs(list) do
    table.insert(rows, {
      value = tostring(i),
      label = s.label or s.name,
    })
  end
  return rows
end

-- Load stations into the UI window
local function loadCategory(cat, forceRefresh)
  currentCat = cat
  sf.storage.set('last_cat', cat)
  local catLabel = getCategoryLabel(cat)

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
    local cached = getCachedStations(currentCat)
    if cached then
      currentList = cached
    else
      sf.speak('Loading ' .. getCategoryLabel(currentCat) .. ' stations', { interrupt = true })
      currentList = fetchStations(currentCat)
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

-- Cycle between Malayalam News and AIR Malayalam
local function cycleCategory()
  local nextCat = (currentCat == 'malayalam_news') and 'air_malayalam' or 'malayalam_news'
  currentIndex = 0
  currentList = {}
  sf.speak('Category set to ' .. getCategoryLabel(nextCat), { interrupt = true })
  loadCategory(nextCat, false)
  if mainWindow and not mainWindow.closed then
    pcall(function() mainWindow:set('cat_select', { value = nextCat }) end)
  end
end

-- Open the main KTS TV Radio window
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

  local formConfig = {
    title = 'KTS TV Radio',
    activity = true,
    items = {
      {
        type = 'label',
        id = 'status',
        label = 'Status: ' .. statusText,
      },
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
              sf.speak('Select a station from the list below', { interrupt = true })
            end
          end
        end,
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
        id = 'btn_next',
        label = 'Next Station',
        onClick = function()
          switchStation(1)
        end,
      },
      {
        type = 'heading',
        id = 'stations_heading',
        label = 'Stations',
      },
      {
        type = 'items',
        id = 'station_list',
        items = {},
        empty = 'Loading stations...',
        actions = { 'Play' },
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
          end
        end,
      },
      {
        type = 'button',
        id = 'btn_refresh',
        label = 'Refresh Stations',
        onClick = function()
          loadCategory(currentCat, true)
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

-- Reading Control with actions (API Version 8)
sf.onReadingControl('tv_radio_controls', function()
  local playTitle = (isPlaying or isBuffering) and 'Stop' or 'Play Last Station'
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
        if isBuffering and currentStation then
          sf.speak('Buffering ' .. currentStation.name, { interrupt = true })
        elseif isPlaying and currentStation then
          sf.speak('Playing ' .. currentStation.name, { interrupt = true })
        elseif currentStation then
          sf.speak('Stopped. Last station ' .. currentStation.name, { interrupt = true })
        else
          sf.speak('KTS TV Radio is stopped', { interrupt = true })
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

sf.onCommand('next_station', function()
  switchStation(1)
end)

sf.onCommand('prev_station', function()
  switchStation(-1)
end)
