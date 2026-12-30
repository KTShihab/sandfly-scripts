local manifest = {
  id = 'shihabudheen.quran-radio',
  name = 'Quran Radio',
  author = 'Shihabudheen K.T',
  version = '1.9.2',
  minApiVersion = 8,
  testedApiVersion = 10,
  description = 'Streams Quran recitation from chosen Qaris, with Surah by Surah Malayalam audio translation, live translation radios, and the translated text read ayah by ayah. Malayalam audio is kept on the phone, so a Surah that has been played once plays again without downloading.\n\nFeatures:\n- Recitation from a list of Qaris\n- Surah by Surah Malayalam audio translation, cached on the phone\n- Live translation radios\n- The translation read as text, down to word and character\n- Choose a Qari, or pick a Surah from a list\n- Play or pause, and play the audio translation\n- Auto-play the next Surah, and announce the Surah and Qari',
  keepLoaded = true,
  permissions = { 'speech', 'input', 'dialogs', 'network', 'java' },
  settings = {
    {
      key = 'autoNext',
      type = 'switch',
      title = 'Auto-play next Surah',
      summary = 'Automatically play the next Surah when the current one finishes.',
      default = true,
    },
    {
      key = 'announceTrack',
      type = 'switch',
      title = 'Announce Surah and Qari on play',
      default = true,
    },
    {
      key = 'autoCacheTranslation',
      type = 'switch',
      title = 'Auto-cache Malayalam audio',
      summary = 'Save played Malayalam Surahs to internal cache for instant replay.',
      default = true,
    },
  },
  readingControls = {
    { id = 'quran_radio', title = 'Quran Radio' },
  },
  commands = {
    { id = 'open_radio', title = 'Quran Radio', menu = true },
    { id = 'play_pause', title = 'Quran Radio Play or Pause' },
    { id = 'play_translation_audio', title = 'Quran Radio Play Audio Translation' },
    { id = 'translation_radios', title = 'Quran Radio Live Translation Radios' },
    { id = 'surah_list', title = 'Quran Radio Surah List' },
    { id = 'select_qari', title = 'Quran Radio Select Qari' },
    { id = 'read_translation', title = 'Quran Radio Read Translation' },
  },
}

-- Curated list of popular Qaris (direct HTTPS MP3 servers)
local DEFAULT_QARIS = {
  { id = 'afs', name = 'Mishary Rashid Alafasy', server = 'https://server8.mp3quran.net/afs/' },
  { id = 'basit', name = 'Abdul Basit Abdul Samad', server = 'https://server7.mp3quran.net/basit/' },
  { id = 'sds', name = 'Abdul Rahman Al-Sudais', server = 'https://server11.mp3quran.net/sds/' },
  { id = 'shur', name = 'Saud Al-Shuraim', server = 'https://server7.mp3quran.net/shur/' },
  { id = 'maher', name = 'Maher Al-Muaiqly', server = 'https://server12.mp3quran.net/maher/' },
  { id = 's_gmd', name = 'Saad Al-Ghamdi', server = 'https://server7.mp3quran.net/s_gmd/' },
  { id = 'yasser', name = 'Yasser Al-Dosari', server = 'https://server11.mp3quran.net/yasser/' },
  { id = 'husr', name = 'Mahmoud Khalil Al-Hussary', server = 'https://server13.mp3quran.net/husr/' },
  { id = 'minsh', name = 'Muhammad Siddiq Al-Minshawi', server = 'https://server10.mp3quran.net/minsh/' },
  { id = 'shatri', name = 'Abu Bakr Al-Shatri', server = 'https://server11.mp3quran.net/shatri/' },
  { id = 'qtm', name = 'Nasser Al-Qatami', server = 'https://server6.mp3quran.net/qtm/' },
  { id = 'jhn', name = 'Abdullah Awad Al-Juhany', server = 'https://server13.mp3quran.net/jhn/' },
}

-- Surah-by-Surah Audio Translation sources
local AUDIO_TRANSLATIONS = {
  {
    id = 'ml_hudainfo',
    name = 'Malayalam - HudaInfo (Archive.org)',
    kind = 'archive',
    archiveId = 'malayalam-meal',
  },
  {
    id = 'en_saheeh_mishary',
    name = 'English - Mishary with Saheeh International',
    kind = 'direct',
    server = 'https://download.quranicaudio.com/quran/mishaari_w_ibrahim_walk_si/',
  },
  {
    id = 'en_pickthall_basit',
    name = 'English - Abdul Basit with Pickthall',
    kind = 'direct',
    server = 'https://download.quranicaudio.com/quran/abdulbaset_with_naeem_sultan_pickthall/',
  },
  {
    id = 'ur_sudais_shuraim',
    name = 'Urdu - Sudais and Shuraim with Urdu Translation',
    kind = 'direct',
    server = 'https://download.quranicaudio.com/quran/sudais_and_shuraim_with_urdu/',
  },
}

-- Available text translation editions from api.alquran.cloud
local TRANSLATIONS = {
  { id = 'ml.abdulhameed', name = 'Malayalam - Abdul Hameed and Parappoor' },
  { id = 'ml.karakunnu', name = 'Malayalam - Karakunnu and Elayavoor' },
  { id = 'en.sahih', name = 'English - Saheeh International' },
  { id = 'en.yusufali', name = 'English - Abdullah Yusuf Ali' },
  { id = 'ur.jalandhry', name = 'Urdu - Fateh Muhammad Jalandhry' },
  { id = 'hi.hindi', name = 'Hindi - Suhel Farooq Khan' },
  { id = 'ta.tamil', name = 'Tamil - Jan Turst Foundation' },
  { id = 'ar.muyassar', name = 'Arabic - Tafsir Al-Muyassar' },
}

-- Text translation reading granularity modes
local READ_MODES = {
  { value = 'ayah', label = 'Ayah by Ayah' },
  { value = 'sentence', label = 'Sentence by Sentence' },
  { value = 'line', label = 'Line by Line' },
  { value = 'word', label = 'Word by Word' },
  { value = 'character', label = 'Character by Character' },
}

-- All 114 Surahs
local SURAHS = {
  'Al-Fatihah', 'Al-Baqarah', 'Ali Imran', 'An-Nisa', 'Al-Maidah', 'Al-Anam',
  'Al-Araf', 'Al-Anfal', 'At-Tawbah', 'Yunus', 'Hud', 'Yusuf',
  'Ar-Rad', 'Ibrahim', 'Al-Hijr', 'An-Nahl', 'Al-Isra', 'Al-Kahf',
  'Maryam', 'Taha', 'Al-Anbya', 'Al-Hajj', 'Al-Muminun', 'An-Nur',
  'Al-Furqan', 'Ash-Shuara', 'An-Naml', 'Al-Qasas', 'Al-Ankabut', 'Ar-Rum',
  'Luqman', 'As-Sajdah', 'Al-Ahzab', 'Saba', 'Fatir', 'Ya-Sin',
  'As-Saffat', 'Sad', 'Az-Zumar', 'Ghafir', 'Fussilat', 'Ash-Shuraa',
  'Az-Zukhruf', 'Ad-Dukhan', 'Al-Jathiyah', 'Al-Ahqaf', 'Muhammad', 'Al-Fath',
  'Al-Hujurat', 'Qaf', 'Adh-Dhariyat', 'At-Tur', 'An-Najm', 'Al-Qamar',
  'Ar-Rahman', 'Al-Waqiah', 'Al-Hadid', 'Al-Mujadila', 'Al-Hashr', 'Al-Mumtahanah',
  'As-Saf', 'Al-Jumuah', 'Al-Munafiqun', 'At-Taghabun', 'At-Talaq', 'At-Tahrim',
  'Al-Mulk', 'Al-Qalam', 'Al-Haqqah', 'Al-Maarij', 'Nuh', 'Al-Jinn',
  'Al-Muzzammil', 'Al-Muddaththir', 'Al-Qiyamah', 'Al-Insan', 'Al-Mursalat', 'An-Naba',
  'An-Naziat', 'Abasa', 'At-Takwir', 'Al-Infitar', 'Al-Mutaffifin', 'Al-Inshiqaq',
  'Al-Buruj', 'At-Tariq', 'Al-Ala', 'Al-Ghashiyah', 'Al-Fajr', 'Al-Balad',
  'Ash-Shams', 'Al-Layl', 'Ad-Duhaa', 'Ash-Sharh', 'At-Tin', 'Al-Alaq',
  'Al-Qadr', 'Al-Bayyinah', 'Az-Zalzalah', 'Al-Adiyat', 'Al-Qariah', 'At-Takathur',
  'Al-Asr', 'Al-Humazah', 'Al-Fil', 'Quraysh', 'Al-Maun', 'Al-Kawthar',
  'Al-Kafirun', 'An-Nasr', 'Al-Masad', 'Al-Ikhlas', 'Al-Falaq', 'An-Nas',
}

-- Runtime state
local state = {
  qari = sf.storage.get('qari', DEFAULT_QARIS[1]),
  surah = sf.storage.get('surah', 1),
  translation = sf.storage.get('translation', TRANSLATIONS[1]),
  audioTranslation = sf.storage.get('audioTranslation', AUDIO_TRANSLATIONS[1]),
  customAudioUrl = sf.storage.get('customAudioUrl', ''),
  readMode = sf.storage.get('readMode', 'ayah'),
  mode = 'recitation', -- recitation, audio_translation, live_radio
  currentTitle = '',
  status = 'Stopped', -- Stopped, Loading, Playing, Paused
  player = nil,
  listeners = nil,
  sessionId = 0,
  mainWindow = nil,
  translationCache = {},
  archiveCache = {},
  cachingInProgress = {},
  cacheThreads = {},
}

-- Upgrade saved HudaInfo entry from older versions
if state.audioTranslation and state.audioTranslation.id == 'ml_hudainfo' and state.audioTranslation.kind ~= 'archive' then
  state.audioTranslation = AUDIO_TRANSLATIONS[1]
  sf.storage.set('audioTranslation', state.audioTranslation)
end

local function saveState()
  sf.storage.set('qari', state.qari)
  sf.storage.set('surah', state.surah)
  sf.storage.set('translation', state.translation)
  sf.storage.set('audioTranslation', state.audioTranslation)
  sf.storage.set('customAudioUrl', state.customAudioUrl)
  sf.storage.set('readMode', state.readMode)
end

local function surahLabel(num)
  local name = SURAHS[num] or 'Unknown'
  return string.format('%d. %s', num, name)
end

local function urlEncodePath(str)
  return (str:gsub('([^%w%-%._~/])', function(c)
    return string.format('%%%02X', string.byte(c))
  end))
end

local function buildSurahUrl(server, surahNum)
  local base = server or ''
  if base:sub(-1) ~= '/' then
    base = base .. '/'
  end
  return string.format('%s%03d.mp3', base, surahNum)
end

-- App-private internal cache directory (always writable on Android 16 without storage permissions)
local function getCacheDir()
  local ok, dir = pcall(function()
    local ActivityThread = java.import('android.app.ActivityThread')
    local File = java.import('java.io.File')
    local app = ActivityThread.currentApplication()
    if not app then
      return nil
    end
    local baseCache = app:getCacheDir()
    if not baseCache then
      return nil
    end
    local cacheDir = java.new(File, baseCache, 'quran_radio_audio')
    if not cacheDir:exists() then
      cacheDir:mkdirs()
    end
    return cacheDir
  end)
  if ok and dir then
    return dir
  end
  return nil
end

local function getCacheFile(sourceId, surahNum)
  local dir = getCacheDir()
  if not dir then
    return nil
  end
  local ok, file = pcall(function()
    local File = java.import('java.io.File')
    local filename = string.format('%s_%03d.mp3', sourceId, surahNum)
    return java.new(File, dir, filename)
  end)
  if ok and file then
    return file
  end
  return nil
end

-- Name of a source's cached files. A custom folder gets its own name, so that a
-- new folder does not replay the audio saved from the old one.
local function cacheSourceId(src)
  local id = src.id or 'trans'
  if src.kind == 'direct' and src.server then
    local sum = 0
    for i = 1, #src.server do
      sum = (sum * 31 + src.server:byte(i)) % 1000000
    end
    id = id .. '_' .. tostring(sum)
  end
  return id
end

local function getCachedFilePath(sourceId, surahNum)
  local file = getCacheFile(sourceId, surahNum)
  if not file then
    return nil
  end
  local ok, valid = pcall(function()
    return file:exists() and file:length() > 10000
  end)
  if ok and valid then
    return file:getAbsolutePath()
  end
  return nil
end

local function clearAudioCache()
  local dir = getCacheDir()
  if not dir then
    sf.speak('Cache directory not found.', { interrupt = true })
    return
  end
  local deleted = 0
  pcall(function()
    local files = dir:listFiles()
    if files then
      for i = 1, #files do
        local f = files[i]
        if f and f:isFile() and f:delete() then
          deleted = deleted + 1
        end
      end
    end
  end)
  sf.speak('Cleared ' .. tostring(deleted) .. ' cached audio files.', { interrupt = true })
end

-- Download MP3 to internal cache in a background Java thread using native InputStream.transferTo
local function cacheUrlInBackground(url, sourceId, surahNum)
  local key = string.format('%s_%03d', sourceId, surahNum)
  if state.cachingInProgress[key] then
    return
  end
  local targetFile = getCacheFile(sourceId, surahNum)
  if not targetFile then
    print('Cache error: could not resolve internal cache directory')
    return
  end

  state.cachingInProgress[key] = true
  local ok, err = pcall(function()
    local Thread = java.import('java.lang.Thread')
    local URL = java.import('java.net.URL')
    local File = java.import('java.io.File')
    local FileOutputStream = java.import('java.io.FileOutputStream')

    local runnable = java.proxy('java.lang.Runnable', {
      run = function()
        local tempFile = nil
        local dlOk, dlErr = pcall(function()
          tempFile = java.new(File, targetFile:getParentFile(), targetFile:getName() .. '.tmp')
          local conn = java.new(URL, url):openConnection()
          conn:setConnectTimeout(20000)
          conn:setReadTimeout(60000)
          conn:setInstanceFollowRedirects(true)
          conn:setRequestProperty('User-Agent', 'Mozilla/5.0')

          local code = conn:getResponseCode()
          if code < 200 or code >= 300 then
            error('server answered ' .. tostring(code))
          end

          local inStream = conn:getInputStream()
          local outStream = java.new(FileOutputStream, tempFile)
          inStream:transferTo(outStream)
          pcall(function()
            outStream:flush()
            outStream:close()
          end)
          pcall(function()
            inStream:close()
          end)

          if tempFile:exists() and tempFile:length() > 10000 then
            if targetFile:exists() then
              targetFile:delete()
            end
            tempFile:renameTo(targetFile)
            print('Cached successfully:', targetFile:getAbsolutePath(), targetFile:length())
          else
            print('Cache incomplete, deleting temp file')
            pcall(function()
              tempFile:delete()
            end)
          end
        end)
        if not dlOk then
          print('Background cache error:', dlErr)
          pcall(function()
            if tempFile then
              tempFile:delete()
            end
          end)
        end
        state.cachingInProgress[key] = nil
        state.cacheThreads[key] = nil
      end,
    })

    local thread = java.new(Thread, runnable)
    state.cacheThreads[key] = { thread, runnable }
    thread:start()
  end)

  if not ok then
    print('Cache thread start error:', err)
    state.cachingInProgress[key] = nil
    state.cacheThreads[key] = nil
  end
end

-- Resolve exact MP3 file URLs for an Archive.org item (persisted in sf.storage)
local function getArchiveSurahUrl(archiveId, surahNum)
  local storageKey = 'archiveMap_v3_' .. archiveId
  local map = state.archiveCache[archiveId]

  if not map then
    local saved = sf.storage.get(storageKey, nil)
    if type(saved) == 'table' and next(saved) ~= nil then
      map = saved
      state.archiveCache[archiveId] = map
    end
  end

  if not map then
    sf.speak('Loading Archive.org track list...', { interrupt = true })
    local metaUrl = 'https://archive.org/metadata/' .. archiveId
    local ok, res = pcall(sf.fetch, metaUrl, { timeout = 20000 })
    if not ok or not res.ok then
      print('Archive metadata fetch failed:', metaUrl)
      return nil
    end

    local jsonOk, data = pcall(res.json, res)
    if not jsonOk then
      data = nil
    end
    if not data or not data.files then
      print('Archive metadata invalid JSON')
      return nil
    end

    local baseUrl = 'https://archive.org/download/' .. archiveId .. '/'

    map = {}
    for _, f in ipairs(data.files) do
      local fname = f.name
      if type(fname) == 'string' then
        local lower = string.lower(fname)
        if lower:sub(-4) == '.mp3' then
          local numStr = fname:match('^(%d%d%d)')
          if numStr then
            local num = tonumber(numStr)
            if num == 0 then
              num = 1 -- The archive names Al-Fatihah 000.
            end
            if num and num >= 1 and num <= 114 then
              local k = tostring(num)
              local is64k = string.find(lower, '_64kb.mp3', 1, true) ~= nil
              if not map[k] or is64k then
                map[k] = baseUrl .. urlEncodePath(fname)
              end
            end
          end
        end
      end
    end

    state.archiveCache[archiveId] = map
    sf.storage.set(storageKey, map)
  end

  return map[tostring(surahNum)]
end

local function updateMainWindow()
  local win = state.mainWindow
  if not win or win.closed then
    return
  end
  pcall(function()
    local info = state.currentTitle
    if info == '' then
      info = surahLabel(state.surah) .. ' - ' .. state.qari.name
    end
    win:set('status_label', {
      label = string.format('Status: %s | %s', state.status, info),
    })
    win:set('btn_play_pause', {
      label = (state.status == 'Playing') and 'Pause' or 'Play',
    })
    win:set('btn_audio_trans_source', {
      label = 'Audio Translation: ' .. state.audioTranslation.name,
    })
    win:set('btn_translation_lang', {
      label = 'Text Translation: ' .. state.translation.name,
    })
  end)
end

local function releasePlayer()
  state.sessionId = state.sessionId + 1
  if state.player then
    local old = state.player
    state.player = nil
    state.listeners = nil
    pcall(function()
      if old:isPlaying() then
        old:stop()
      end
    end)
    pcall(function()
      old:reset()
    end)
    pcall(function()
      old:release()
    end)
  end
end

local playSurah -- forward declaration
local playAudioTranslationSurah -- forward declaration

local function stopPlayback(silent)
  releasePlayer()
  state.status = 'Stopped'
  updateMainWindow()
  if not silent then
    sf.speak('Stopped', { interrupt = true })
  end
end

-- Core MediaPlayer streaming helper
local function streamUrl(url, title, allowAutoNext)
  releasePlayer()
  local mySession = state.sessionId
  state.status = 'Loading'
  state.currentTitle = title
  updateMainWindow()

  if sf.settings.get('announceTrack') then
    sf.speak('Loading ' .. title, { interrupt = true })
  end

  print('Streaming source:', url)

  local ok, err = pcall(function()
    local MediaPlayer = java.import('android.media.MediaPlayer')
    local AudioManager = java.import('android.media.AudioManager')

    local mp = java.new(MediaPlayer)
    state.player = mp

    local attrOk = pcall(function()
      local AudioAttributes = java.import('android.media.AudioAttributes')
      local AudioAttributesBuilder = java.import('android.media.AudioAttributes$Builder')
      local builder = java.new(AudioAttributesBuilder)
      builder:setUsage(AudioAttributes.USAGE_MEDIA)
      builder:setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
      mp:setAudioAttributes(builder:build())
    end)
    if not attrOk then
      pcall(function()
        mp:setAudioStreamType(AudioManager.STREAM_MUSIC)
      end)
    end

    local onPrepared = java.proxy('android.media.MediaPlayer$OnPreparedListener', {
      onPrepared = function()
        if state.sessionId ~= mySession or not state.player then
          return
        end
        local started, startErr = pcall(function()
          mp:start()
        end)
        if started then
          state.status = 'Playing'
          updateMainWindow()
          if sf.settings.get('announceTrack') then
            sf.speak('Playing ' .. title, { interrupt = true })
          end
        else
          print('Start error:', startErr)
          releasePlayer()
          state.status = 'Stopped'
          updateMainWindow()
          sf.speak('Could not start playback.', { interrupt = true })
        end
      end,
    })

    local onCompletion = java.proxy('android.media.MediaPlayer$OnCompletionListener', {
      onCompletion = function()
        if state.sessionId ~= mySession then
          return
        end
        if allowAutoNext and sf.settings.get('autoNext') and state.surah < 114 then
          sf.run(function()
            if state.mode == 'audio_translation' then
              playAudioTranslationSurah(state.surah + 1)
            else
              playSurah(state.surah + 1)
            end
          end)
        else
          local wasAutoNext = allowAutoNext and sf.settings.get('autoNext')
          releasePlayer()
          state.status = 'Stopped'
          updateMainWindow()
          if wasAutoNext then
            sf.speak('Finished ' .. surahLabel(state.surah), { interrupt = true })
          end
        end
      end,
    })

    local onError = java.proxy('android.media.MediaPlayer$OnErrorListener', {
      onError = function(_, what, extra)
        if state.sessionId ~= mySession then
          return true
        end
        print('MediaPlayer onError:', what, extra)
        releasePlayer()
        state.status = 'Stopped'
        updateMainWindow()
        sf.speak('Playback error. Check internet connection or try another source.', { interrupt = true })
        return true
      end,
    })

    state.listeners = { onPrepared, onCompletion, onError }

    mp:setOnPreparedListener(onPrepared)
    mp:setOnCompletionListener(onCompletion)
    mp:setOnErrorListener(onError)
    mp:setDataSource(url)
    mp:prepareAsync()
  end)

  if not ok then
    releasePlayer()
    state.status = 'Stopped'
    updateMainWindow()
    print('MediaPlayer setup error:', err)
    sf.speak('Could not start audio playback.', { interrupt = true })
  end
end

playSurah = function(surahNum)
  if surahNum < 1 then
    surahNum = 114
  elseif surahNum > 114 then
    surahNum = 1
  end
  state.surah = surahNum
  state.mode = 'recitation'
  saveState()

  local url = buildSurahUrl(state.qari.server, state.surah)
  local title = surahLabel(state.surah) .. ', ' .. state.qari.name
  streamUrl(url, title, true)
end

playAudioTranslationSurah = function(surahNum)
  if surahNum < 1 then
    surahNum = 114
  elseif surahNum > 114 then
    surahNum = 1
  end
  state.surah = surahNum
  state.mode = 'audio_translation'
  saveState()

  local src = state.audioTranslation
  local title = surahLabel(state.surah) .. ', ' .. src.name

  -- Play immediately from local cache if already saved
  local cachedPath = getCachedFilePath(cacheSourceId(src), state.surah)
  if cachedPath then
    streamUrl(cachedPath, title .. ' (Cached)', true)
    return
  end

  local url
  if src.kind == 'archive' and src.archiveId then
    url = getArchiveSurahUrl(src.archiveId, state.surah)
    if not url then
      sf.speak('Could not find audio file for ' .. surahLabel(state.surah) .. ' on Archive.org.', { interrupt = true })
      return
    end
  else
    url = buildSurahUrl(src.server, state.surah)
  end

  streamUrl(url, title, true)

  -- Save in background for instant playback next time
  if sf.settings.get('autoCacheTranslation') then
    cacheUrlInBackground(url, cacheSourceId(src), state.surah)
  end
end

local function playNextSurah()
  if state.mode == 'audio_translation' then
    playAudioTranslationSurah(state.surah + 1)
  else
    playSurah(state.surah + 1)
  end
end

local function playPrevSurah()
  if state.mode == 'audio_translation' then
    playAudioTranslationSurah(state.surah - 1)
  else
    playSurah(state.surah - 1)
  end
end

local function togglePlayPause()
  if state.player then
    local ok, playing = pcall(function()
      return state.player:isPlaying()
    end)
    if ok and playing then
      pcall(function()
        state.player:pause()
      end)
      state.status = 'Paused'
      updateMainWindow()
      sf.speak('Paused', { interrupt = true })
      return
    elseif ok and state.status == 'Paused' then
      pcall(function()
        state.player:start()
      end)
      state.status = 'Playing'
      updateMainWindow()
      sf.speak('Resumed', { interrupt = true })
      return
    end
  end
  if state.mode == 'audio_translation' then
    playAudioTranslationSurah(state.surah)
  else
    playSurah(state.surah)
  end
end

-- Browse Live Translation Radios from mp3quran.net (includes Malayalam and other languages)
local function openTranslationRadios()
  sf.speak('Loading live translation radios...', { interrupt = true })
  local ok, res = pcall(sf.fetch, 'https://mp3quran.net/api/v3/radios?language=eng', { timeout = 15000 })
  if not ok or not res.ok then
    sf.speak('Could not load live radios. Check internet connection.', { interrupt = true })
    return
  end

  local jsonOk, data = pcall(res.json, res)
  if not jsonOk then
    data = nil
  end
  if not data or not data.radios then
    sf.speak('No live radios found.', { interrupt = true })
    return
  end

  local malayalamOptions = {}
  local translationOptions = {}
  local radioMap = {}

  for _, r in ipairs(data.radios) do
    if r.url and r.name then
      local key = tostring(r.id or r.url)
      local lower = string.lower(r.name)
      radioMap[key] = { name = r.name, url = r.url }
      if string.find(lower, 'malayalam', 1, true) then
        malayalamOptions[#malayalamOptions + 1] = { value = key, label = r.name }
      elseif string.find(lower, 'translation', 1, true) or string.find(lower, 'meaning', 1, true) then
        translationOptions[#translationOptions + 1] = { value = key, label = r.name }
      end
    end
  end

  local options = {}
  for _, item in ipairs(malayalamOptions) do
    options[#options + 1] = item
  end
  for _, item in ipairs(translationOptions) do
    options[#options + 1] = item
  end

  if #options == 0 then
    for _, r in ipairs(data.radios) do
      if r.url and r.name then
        local key = tostring(r.id or r.url)
        radioMap[key] = { name = r.name, url = r.url }
        options[#options + 1] = { value = key, label = r.name }
      end
    end
  end

  if #options == 0 then
    sf.speak('No live radios found.', { interrupt = true })
    return
  end

  local picked = sf.ui.choose('Live Translation Radios', options)
  if picked and radioMap[picked] then
    local radio = radioMap[picked]
    state.mode = 'live_radio'
    streamUrl(radio.url, radio.name, false)
  end
end

-- Select Surah-by-Surah Audio Translation source or set custom MP3 base URL
local function chooseAudioTranslationSource()
  local options = {}
  for i, src in ipairs(AUDIO_TRANSLATIONS) do
    options[#options + 1] = { value = tostring(i), label = src.name }
  end
  if state.customAudioUrl ~= '' then
    options[#options + 1] = {
      value = '__CUSTOM_USE__',
      label = 'Custom Audio Translation (' .. state.customAudioUrl .. ')',
    }
  end
  options[#options + 1] = {
    value = '__CUSTOM_SET__',
    label = 'Set Custom MP3 Folder URL (001.mp3 - 114.mp3)...',
  }

  local picked = sf.ui.choose('Select Audio Translation', options)
  if not picked then
    return
  end

  if picked == '__CUSTOM_SET__' then
    local entered = sf.ui.prompt('Custom Audio Translation URL', {
      text = state.customAudioUrl,
      hint = 'Base folder URL containing 001.mp3 to 114.mp3',
    })
    if entered and entered ~= '' then
      state.customAudioUrl = entered
      state.audioTranslation = {
        id = 'custom',
        name = 'Custom Audio Translation',
        kind = 'direct',
        server = entered,
      }
      saveState()
      updateMainWindow()
      playAudioTranslationSurah(state.surah)
    end
    return
  end

  if picked == '__CUSTOM_USE__' then
    state.audioTranslation = {
      id = 'custom',
      name = 'Custom Audio Translation',
      kind = 'direct',
      server = state.customAudioUrl,
    }
    saveState()
    updateMainWindow()
    playAudioTranslationSurah(state.surah)
    return
  end

  local idx = tonumber(picked)
  if idx and AUDIO_TRANSLATIONS[idx] then
    state.audioTranslation = AUDIO_TRANSLATIONS[idx]
    saveState()
    updateMainWindow()
    playAudioTranslationSurah(state.surah)
  end
end

-- Choose Qari from curated list or fetch online list
local function chooseQari()
  local options = {
    { value = '__ONLINE__', label = 'Browse All Qaris (Online)...' },
  }
  for i, q in ipairs(DEFAULT_QARIS) do
    options[#options + 1] = { value = tostring(i), label = q.name }
  end

  local picked = sf.ui.choose('Select Qari', options, { selected = state.qari.name })
  if not picked then
    return
  end

  if picked == '__ONLINE__' then
    sf.speak('Fetching Qari list...', { interrupt = true })
    local ok, res = pcall(sf.fetch, 'https://mp3quran.net/api/v3/reciters?language=eng', { timeout = 15000 })
    if not ok or not res.ok then
      sf.speak('Could not load online Qari list.', { interrupt = true })
      return
    end
    local jsonOk, data = pcall(res.json, res)
    if not jsonOk then
      data = nil
    end
    if not data or not data.reciters then
      sf.speak('No Qaris found.', { interrupt = true })
      return
    end

    local onlineOptions = {}
    local onlineMap = {}
    for _, rec in ipairs(data.reciters) do
      -- Use the moshaf with the most surahs: a Qari's first one is sometimes a
      -- short selection, and most of the 114 files are then missing.
      local best
      if rec.moshaf then
        for _, m in ipairs(rec.moshaf) do
          if m.server and (not best or (m.surah_total or 0) > (best.surah_total or 0)) then
            best = m
          end
        end
      end
      if best then
        local key = tostring(rec.id)
        local label = rec.name or ('Qari ' .. key)
        onlineOptions[#onlineOptions + 1] = { value = key, label = label }
        onlineMap[key] = {
          id = key,
          name = label,
          server = best.server,
        }
      end
    end

    if #onlineOptions == 0 then
      sf.speak('No Qaris available.', { interrupt = true })
      return
    end

    local onlinePicked = sf.ui.choose('All Online Qaris', onlineOptions)
    if onlinePicked and onlineMap[onlinePicked] then
      state.qari = onlineMap[onlinePicked]
      saveState()
      updateMainWindow()
      playSurah(state.surah)
    end
    return
  end

  local idx = tonumber(picked)
  if idx and DEFAULT_QARIS[idx] then
    state.qari = DEFAULT_QARIS[idx]
    saveState()
    updateMainWindow()
    playSurah(state.surah)
  end
end

-- Choose Surah from all 114 Surahs
local function chooseSurah()
  local options = {}
  for i = 1, #SURAHS do
    options[i] = { value = tostring(i), label = surahLabel(i) }
  end
  local picked = sf.ui.choose('All Surahs', options, { selected = tostring(state.surah) })
  if picked then
    local num = tonumber(picked)
    if num then
      if state.mode == 'audio_translation' then
        playAudioTranslationSurah(num)
      else
        playSurah(num)
      end
    end
  end
end

-- Choose Text Translation Edition
local function chooseTranslationEdition()
  local options = {}
  for i, t in ipairs(TRANSLATIONS) do
    options[i] = { value = tostring(i), label = t.name }
  end
  local picked = sf.ui.choose('Select Text Translation', options)
  if picked then
    local idx = tonumber(picked)
    if idx and TRANSLATIONS[idx] then
      state.translation = TRANSLATIONS[idx]
      saveState()
      updateMainWindow()
      sf.speak('Text translation set to ' .. state.translation.name, { interrupt = true })
    end
  end
end

-- Fetch text translation ayahs with in-memory caching
local function fetchTranslationAyahs(surahNum, editionId)
  local cacheKey = tostring(surahNum) .. ':' .. tostring(editionId)
  if state.translationCache[cacheKey] then
    return state.translationCache[cacheKey]
  end

  local url = string.format(
    'https://api.alquran.cloud/v1/surah/%d/%s',
    surahNum,
    editionId
  )
  local ok, res = pcall(sf.fetch, url, { timeout = 15000 })
  if not ok or not res.ok then
    return nil
  end

  local jsonOk, decoded = pcall(res.json, res)
  if not jsonOk then
    decoded = nil
  end
  if not decoded or not decoded.data or not decoded.data.ayahs then
    return nil
  end

  state.translationCache[cacheKey] = decoded.data.ayahs
  return decoded.data.ayahs
end

-- Split ayahs into swipeable units based on selected reading mode
local function buildTranslationUnits(ayahs, readMode)
  local units = {}

  if readMode == 'ayah' then
    for i, a in ipairs(ayahs) do
      units[#units + 1] = string.format('%d. %s', a.numberInSurah or i, a.text or '')
    end
    return units
  end

  if readMode == 'sentence' then
    for i, a in ipairs(ayahs) do
      local num = a.numberInSurah or i
      local text = (a.text or ''):gsub('^%s+', ''):gsub('%s+$', '')
      if text ~= '' then
        local first = true
        local rest = text
        while rest ~= '' do
          local s, e = rest:find('[%.%!%?]+%s*')
          local chunk
          if s then
            chunk = rest:sub(1, e):gsub('%s+$', '')
            rest = rest:sub(e + 1):gsub('^%s+', '')
          else
            chunk = rest
            rest = ''
          end
          if chunk ~= '' then
            if first then
              units[#units + 1] = string.format('%d. %s', num, chunk)
              first = false
            else
              units[#units + 1] = chunk
            end
          end
        end
      end
    end
    return units
  end

  if readMode == 'line' then
    for i, a in ipairs(ayahs) do
      local num = a.numberInSurah or i
      local text = (a.text or ''):gsub('\r\n', '\n')
      local firstLine = true
      for rawLine in (text .. '\n'):gmatch('(.-)\n') do
        local trimmed = rawLine:gsub('^%s+', ''):gsub('%s+$', '')
        if trimmed ~= '' then
          local current = firstLine and (tostring(num) .. '. ') or ''
          firstLine = false
          local currentLen = utf8.len(current) or #current
          for word in trimmed:gmatch('%S+') do
            local wLen = utf8.len(word) or #word
            if current ~= '' and currentLen + wLen + 1 > 70 then
              units[#units + 1] = current
              current = word
              currentLen = wLen
            else
              if current == '' or current:sub(-1) == ' ' then
                current = current .. word
              else
                current = current .. ' ' .. word
                currentLen = currentLen + 1
              end
              currentLen = currentLen + wLen
            end
          end
          if current ~= '' then
            units[#units + 1] = current
          end
        end
      end
    end
    return units
  end

  if readMode == 'word' then
    for i, a in ipairs(ayahs) do
      local num = a.numberInSurah or i
      local text = a.text or ''
      local firstWord = true
      for word in text:gmatch('%S+') do
        if firstWord then
          units[#units + 1] = string.format('%d. %s', num, word)
          firstWord = false
        else
          units[#units + 1] = word
        end
      end
    end
    return units
  end

  if readMode == 'character' then
    for i, a in ipairs(ayahs) do
      local num = a.numberInSurah or i
      local text = string.format('%d. %s', num, a.text or '')
      for _, code in utf8.codes(text) do
        local ch = utf8.char(code)
        if ch == ' ' then
          units[#units + 1] = 'Space'
        elseif ch ~= '\n' and ch ~= '\r' then
          units[#units + 1] = ch
        end
      end
    end
    return units
  end

  return units
end

local function readModeLabel(modeVal)
  for _, m in ipairs(READ_MODES) do
    if m.value == modeVal then
      return m.label
    end
  end
  return 'Ayah by Ayah'
end

-- Display paginated, individually swipeable text translation for current Surah
local function openTranslation(startPage)
  sf.speak('Loading text translation for ' .. surahLabel(state.surah), { interrupt = true })
  local ayahs = fetchTranslationAyahs(state.surah, state.translation.id)
  if not ayahs or #ayahs == 0 then
    sf.speak('Could not load translation. Check internet connection.', { interrupt = true })
    return
  end

  local units = buildTranslationUnits(ayahs, state.readMode)
  if #units == 0 then
    sf.speak('No text available for this mode.', { interrupt = true })
    return
  end

  local perPage = 25
  local totalPages = math.max(1, math.ceil(#units / perPage))
  local currentPage = startPage or 1
  if currentPage < 1 then
    currentPage = 1
  elseif currentPage > totalPages then
    currentPage = totalPages
  end

  local transWin

  local function showPageWindow(page)
    if transWin and not transWin.closed then
      transWin:close()
    end

    local startIdx = (page - 1) * perPage + 1
    local endIdx = math.min(#units, page * perPage)

    local items = {
      {
        type = 'heading',
        id = 'page_info',
        label = string.format(
          '%s - %s | %s (Page %d of %d)',
          surahLabel(state.surah),
          state.translation.name,
          readModeLabel(state.readMode),
          page,
          totalPages
        ),
      },
      {
        type = 'list',
        id = 'read_mode_select',
        label = 'Reading Mode',
        items = READ_MODES,
        value = state.readMode,
        onChange = function(newMode)
          if newMode and newMode ~= state.readMode then
            state.readMode = newMode
            saveState()
            sf.speak('Reading mode set to ' .. readModeLabel(newMode), { interrupt = true })
            if transWin and not transWin.closed then
              transWin:close()
            end
            openTranslation(1)
          end
        end,
      },
    }

    -- Add each unit (Ayah / Sentence / Line / Word / Character) as a separate swipeable label
    for i = startIdx, endIdx do
      items[#items + 1] = {
        type = 'label',
        id = 'unit_' .. tostring(i - startIdx + 1),
        label = units[i],
        selectable = true,
      }
    end

    items[#items + 1] = {
      type = 'button',
      id = 'btn_prev_page',
      label = 'Previous Page',
      enabled = page > 1,
      onClick = function()
        if page > 1 then
          showPageWindow(page - 1)
        end
      end,
    }

    items[#items + 1] = {
      type = 'button',
      id = 'btn_next_page',
      label = 'Next Page',
      enabled = page < totalPages,
      onClick = function()
        if page < totalPages then
          showPageWindow(page + 1)
        end
      end,
    }

    items[#items + 1] = {
      type = 'button',
      id = 'btn_change_lang',
      label = 'Change Text Translation Language',
      onClick = function()
        chooseTranslationEdition()
        if transWin and not transWin.closed then
          transWin:close()
        end
        openTranslation(1)
      end,
    }

    transWin = sf.ui.window({
      title = 'Translation: ' .. surahLabel(state.surah),
      activity = true,
      items = items,
    })
  end

  showPageWindow(currentPage)
end

-- Main Quran Radio UI Window
local function openMainWindow()
  if state.mainWindow and not state.mainWindow.closed then
    state.mainWindow:close()
  end

  local info = state.currentTitle
  if info == '' then
    info = surahLabel(state.surah) .. ' - ' .. state.qari.name
  end

  state.mainWindow = sf.ui.window({
    title = 'Quran Radio',
    activity = true,
    items = {
      {
        type = 'heading',
        id = 'status_label',
        label = string.format('Status: %s | %s', state.status, info),
      },
      {
        type = 'button',
        id = 'btn_play_pause',
        label = (state.status == 'Playing') and 'Pause' or 'Play',
        onClick = function()
          togglePlayPause()
        end,
      },
      {
        type = 'button',
        id = 'btn_play_recitation',
        label = 'Play Arabic Recitation',
        onClick = function()
          playSurah(state.surah)
        end,
      },
      {
        type = 'button',
        id = 'btn_play_audio_trans',
        label = 'Play Audio Translation (' .. state.audioTranslation.name .. ')',
        onClick = function()
          playAudioTranslationSurah(state.surah)
        end,
      },
      {
        type = 'button',
        id = 'btn_stop',
        label = 'Stop',
        onClick = function()
          stopPlayback(false)
        end,
      },
      {
        type = 'button',
        id = 'btn_prev',
        label = 'Previous Surah',
        onClick = function()
          playPrevSurah()
        end,
      },
      {
        type = 'button',
        id = 'btn_next',
        label = 'Next Surah',
        onClick = function()
          playNextSurah()
        end,
      },
      {
        type = 'button',
        id = 'btn_surah_list',
        label = 'All Surahs (1 - 114)',
        onClick = function()
          chooseSurah()
        end,
      },
      {
        type = 'button',
        id = 'btn_qari',
        label = 'Select Qari',
        onClick = function()
          chooseQari()
        end,
      },
      {
        type = 'button',
        id = 'btn_audio_trans_source',
        label = 'Audio Translation: ' .. state.audioTranslation.name,
        onClick = function()
          chooseAudioTranslationSource()
        end,
      },
      {
        type = 'button',
        id = 'btn_live_trans_radios',
        label = 'Live Translation Radios (Online)',
        onClick = function()
          openTranslationRadios()
        end,
      },
      {
        type = 'button',
        id = 'btn_translation',
        label = 'Read Translation (Text)',
        onClick = function()
          openTranslation(1)
        end,
      },
      {
        type = 'button',
        id = 'btn_translation_lang',
        label = 'Text Translation: ' .. state.translation.name,
        onClick = function()
          chooseTranslationEdition()
        end,
      },
      {
        type = 'button',
        id = 'btn_clear_cache',
        label = 'Clear Audio Cache',
        onClick = function()
          clearAudioCache()
        end,
      },
    },
    onClose = function()
      state.mainWindow = nil
    end,
  })
end

-- Reading Control with Actions (Swipe Up/Down to browse, Double-tap to activate)
sf.onReadingControl('quran_radio', function()
  local playLabel = (state.status == 'Playing') and 'Pause' or 'Play'
  return {
    {
      title = playLabel .. ' (' .. surahLabel(state.surah) .. ')',
      run = function()
        togglePlayPause()
      end,
    },
    {
      title = 'Play Audio Translation (' .. state.audioTranslation.name .. ')',
      run = function()
        playAudioTranslationSurah(state.surah)
      end,
    },
    {
      title = 'Play Arabic Recitation (' .. state.qari.name .. ')',
      run = function()
        playSurah(state.surah)
      end,
    },
    {
      title = 'Stop',
      run = function()
        stopPlayback(false)
      end,
    },
    {
      title = 'Next Surah',
      run = function()
        playNextSurah()
      end,
    },
    {
      title = 'Previous Surah',
      run = function()
        playPrevSurah()
      end,
    },
    {
      title = 'Select Surah',
      run = function()
        chooseSurah()
      end,
    },
    {
      title = 'Select Qari (' .. state.qari.name .. ')',
      run = function()
        chooseQari()
      end,
    },
    {
      title = 'Select Audio Translation Source',
      run = function()
        chooseAudioTranslationSource()
      end,
    },
    {
      title = 'Live Translation Radios',
      run = function()
        openTranslationRadios()
      end,
    },
    {
      title = 'Read Translation (Text)',
      run = function()
        openTranslation(1)
      end,
    },
    {
      title = 'Open Quran Radio Window',
      run = function()
        openMainWindow()
      end,
    },
  }
end)

-- Command handlers
sf.onCommand('open_radio', function()
  openMainWindow()
end)

sf.onCommand('play_pause', function()
  togglePlayPause()
end)

sf.onCommand('play_translation_audio', function()
  playAudioTranslationSurah(state.surah)
end)

sf.onCommand('translation_radios', function()
  openTranslationRadios()
end)

sf.onCommand('surah_list', function()
  chooseSurah()
end)

sf.onCommand('select_qari', function()
  chooseQari()
end)

sf.onCommand('read_translation', function()
  openTranslation(1)
end)
