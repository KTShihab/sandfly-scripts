local manifest = {
  id = 'favorite-text',
  name = 'Favorite Text',
  version = '4.4',
  author = 'Shihabudheen K.T',
  minApiVersion = 8,
  testedApiVersion = 8,
  description = 'Keeps the text you use again and again, and puts it into any edit box. Save a snippet from the field you are in, from the clipboard, from the last thing SandFly said, or type a new one. Snippets are grouped in categories, can be searched and pinned to the top, and can hold {date}, {time}, {day} and {clipboard}, which change each time one is used.\n\nFeatures:\n- A manager window with categories, search and pinning\n- Insert a snippet into the focused edit box, or copy it\n- Save text from the field, the clipboard or the last spoken phrase\n- Dynamic text: {date}, {time}, {day} and {clipboard}\n- Backup and restore with a file or the clipboard\n- Commands, reading controls and an entry in the edit box Actions menu',
  permissions = { 'screen', 'actions', 'speech', 'input', 'clipboard', 'system', 'dialogs', 'files' },
  settings = {
    {
      key = 'insertMode',
      type = 'list',
      title = 'Default insert mode in edit fields',
      default = 'append',
      options = {
        { value = 'append', label = 'Append to existing text' },
        { value = 'newline', label = 'Append on a new line' },
        { value = 'cursor', label = 'Insert at cursor position' },
        { value = 'replace', label = 'Replace existing text' },
      },
    },
    { key = 'expandVariables', type = 'switch', title = 'Expand {date}, {time}, {day}, and {clipboard}', default = true },
    { key = 'showInEditActions', type = 'switch', title = 'Show "Insert favorite text" in edit box Actions menu', default = true },
    { key = 'enableReadingControl', type = 'switch', title = 'Enable Favorite Text reading controls', default = true },
    { key = 'soundFeedback', type = 'switch', title = 'Sound feedback', default = true },
  },
  readingControls = {
    { id = 'fav_snippets', title = 'Favorite Text' },
    { id = 'fav_categories', title = 'Favorite Text Categories' },
  },
  commands = {
    { id = 'favOpen', title = 'Favorite Text: Open manager window', menu = true },
    { id = 'favQuickInsert', title = 'Favorite Text: Quick insert or copy' },
    { id = 'favAddFocused', title = 'Favorite Text: Save focused text' },
    { id = 'favAddClipboard', title = 'Favorite Text: Save clipboard text' },
    { id = 'favAddLastSpoken', title = 'Favorite Text: Save last spoken phrase' },
    { id = 'favAddCustom', title = 'Favorite Text: Add new snippet' },
  },
}

-- ============================================================================
-- Constants, Settings & State
-- ============================================================================

local JSON = sf.json or json
local STORAGE_KEY = 'kts_favorites_items_v2'
local CATEGORIES_KEY = 'kts_favorites_categories_v1'
local BACKUP_FILE_PATH = 'Documents/favorite_text_backup.json'
local MAX_ITEMS = 500
local MAX_CATEGORIES = 40

local DEFAULT_CATEGORIES = {
  'General',
  'Personal',
  'Work',
  'Messages',
  'Links',
  'Templates',
}

local SNIPPET_ROW_ACTIONS = {
  'Insert into edit box',
  'Copy to clipboard',
  'Pin / Unpin',
  'Edit snippet',
  'Move up',
  'Move down',
  'Share',
  'View full text',
  'Delete',
}

local CATEGORY_ROW_ACTIONS = {
  'Filter by category',
  'Create new category',
  'Move category up',
  'Move category down',
  'Rename category',
  'Delete category',
}

local function getStrSetting(key, fallback)
  if sf.settings and type(sf.settings.get) == 'function' then
    local ok, val = pcall(sf.settings.get, key)
    if ok and val ~= nil and val ~= '' then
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
  insertMode = getStrSetting('insertMode', 'append'),
  expandVariables = getBoolSetting('expandVariables', true),
  showInEditActions = getBoolSetting('showInEditActions', true),
  enableReadingControl = getBoolSetting('enableReadingControl', true),
  soundFeedback = getBoolSetting('soundFeedback', true),
}

local runtime = {
  mainWindow = nil,
  searchQuery = '',
  filterCategory = 'All',
  cachedList = nil,
  cachedCategories = nil,
}

-- ============================================================================
-- Forward Declarations
-- ============================================================================

local loadFavorites
local saveFavorites
local openMainWindow
local refreshMainWindow
local openSnippetEditorDialog
local openSnippetActionDialog
local openCategoryActionDialog
local openToolsDialog

-- ============================================================================
-- String, Feedback & Clipboard Helpers
-- ============================================================================

local function trim(s)
  if type(s) ~= 'string' then return '' end
  return (s:match('^%s*(.-)%s*$'))
end

local function playCue(name)
  if cfg.soundFeedback and type(sf.playSound) == 'function' then
    pcall(sf.playSound, name)
  end
end

local function say(text)
  if text and text ~= '' then
    pcall(sf.speak, text, { interrupt = true })
  end
end

local function setClipboard(text)
  if type(text) ~= 'string' or text == '' then return false end
  local ok = pcall(function() sf.clipboard.set(text) end)
  return ok
end

local function getClipboard()
  local ok, res = pcall(function() return sf.clipboard.get() end)
  if ok and type(res) == 'string' then
    return trim(res)
  end
  return ''
end

local function generateId()
  return tostring(os.time()) .. '_' .. tostring(math.floor(sf.clock())) .. '_' .. tostring(math.random(100, 999))
end

local function makeAutoTitle(text)
  local singleLine = trim(text):gsub('%s+', ' ')
  if #singleLine <= 42 then
    return singleLine
  end
  return singleLine:sub(1, 39) .. '...'
end

local function expandDynamicVariables(rawText)
  if not cfg.expandVariables or type(rawText) ~= 'string' then
    return rawText
  end
  local result = rawText
  if result:find('{date}', 1, true) then
    result = result:gsub('{date}', os.date('%B %d, %Y'))
  end
  if result:find('{time}', 1, true) then
    result = result:gsub('{time}', os.date('%I:%M %p'))
  end
  if result:find('{day}', 1, true) then
    result = result:gsub('{day}', os.date('%A'))
  end
  if result:find('{clipboard}', 1, true) then
    local clip = getClipboard()
    result = result:gsub('{clipboard}', function() return clip end)
  end
  return result
end

-- ============================================================================
-- Categories Store & Operations
-- ============================================================================

local function copyDefaultCategories()
  local out = {}
  for _, c in ipairs(DEFAULT_CATEGORIES) do
    out[#out + 1] = c
  end
  return out
end

local function loadCategories(forceReload)
  if not forceReload and type(runtime.cachedCategories) == 'table' and #runtime.cachedCategories > 0 then
    return runtime.cachedCategories
  end

  local ok, raw = pcall(sf.storage.get, CATEGORIES_KEY)
  if ok and type(raw) == 'string' and raw ~= '' then
    local okDec, decoded = pcall(JSON.decode, raw)
    if okDec and type(decoded) == 'table' then
      local cleaned = {}
      local seen = {}
      for _, c in ipairs(decoded) do
        local name = trim(tostring(c or ''))
        if name ~= '' and name:lower() ~= 'all' and not seen[name:lower()] then
          seen[name:lower()] = true
          cleaned[#cleaned + 1] = name
        end
      end
      if #cleaned > 0 then
        runtime.cachedCategories = cleaned
        return runtime.cachedCategories
      end
    end
  end

  runtime.cachedCategories = copyDefaultCategories()
  return runtime.cachedCategories
end

local function saveCategories(cats)
  local cleaned = {}
  local seen = {}
  for _, c in ipairs(cats or {}) do
    local name = trim(tostring(c or ''))
    if name ~= '' and name:lower() ~= 'all' and not seen[name:lower()] and #cleaned < MAX_CATEGORIES then
      seen[name:lower()] = true
      cleaned[#cleaned + 1] = name
    end
  end
  if #cleaned == 0 then
    cleaned = copyDefaultCategories()
  end

  runtime.cachedCategories = cleaned
  local okEnc, encoded = pcall(JSON.encode, cleaned)
  if okEnc and type(encoded) == 'string' then
    pcall(sf.storage.set, CATEGORIES_KEY, encoded)
    return true
  end
  return false
end

local function findCategoryIndex(cats, catName)
  if type(catName) ~= 'string' or catName == '' then return nil end
  for i, c in ipairs(cats) do
    if c == catName then
      return i
    end
  end
  local targetLow = catName:lower()
  for i, c in ipairs(cats) do
    if c:lower() == targetLow then
      return i
    end
  end
  return nil
end

local function ensureCategoryExists(catName)
  local name = trim(catName or '')
  if name == '' or name:lower() == 'all' then
    return 'General'
  end
  local cats = loadCategories(false)
  local idx = findCategoryIndex(cats, name)
  if idx then
    return cats[idx]
  end
  cats[#cats + 1] = name
  saveCategories(cats)
  return name
end

local function getActiveFilterCategory()
  local active = runtime.filterCategory
  if not active or active == '' or active == 'All' then
    return 'All'
  end
  local cats = loadCategories(false)
  local idx = findCategoryIndex(cats, active)
  if idx then
    return cats[idx]
  end
  runtime.filterCategory = 'All'
  return 'All'
end

local function getSnippetsForActiveCategory(forceReload)
  local list = loadFavorites(forceReload)
  local activeCat = getActiveFilterCategory()
  if activeCat == 'All' then
    return list, activeCat
  end

  local filtered = {}
  for _, item in ipairs(list) do
    if item.category == activeCat then
      filtered[#filtered + 1] = item
    end
  end
  return filtered, activeCat
end

-- ============================================================================
-- Persistent Storage & Migration (Preserves v3.3 String Array Data)
-- ============================================================================

local function normalizeSnippetRecord(rawItem, indexFallback)
  if type(rawItem) == 'string' then
    local cleaned = trim(rawItem)
    if cleaned == '' then return nil end
    return {
      id = 'legacy_' .. tostring(indexFallback or 1) .. '_' .. tostring(#cleaned),
      title = makeAutoTitle(cleaned),
      text = cleaned,
      category = 'General',
      pinned = false,
      createdAt = os.time(),
    }
  elseif type(rawItem) == 'table' then
    local txt = trim(rawItem.text or '')
    if txt == '' then return nil end
    local ttl = trim(rawItem.title or '')
    if ttl == '' then ttl = makeAutoTitle(txt) end
    local cat = ensureCategoryExists(rawItem.category)
    return {
      id = (type(rawItem.id) == 'string' and rawItem.id ~= '') and rawItem.id or generateId(),
      title = ttl,
      text = txt,
      category = cat,
      pinned = rawItem.pinned == true,
      createdAt = tonumber(rawItem.createdAt) or os.time(),
    }
  end
  return nil
end

local function sortFavoritesWithPinnedFirst(list)
  local pinned = {}
  local normal = {}
  for _, item in ipairs(list) do
    if item.pinned then
      pinned[#pinned + 1] = item
    else
      normal[#normal + 1] = item
    end
  end
  local combined = {}
  for _, item in ipairs(pinned) do
    combined[#combined + 1] = item
  end
  for _, item in ipairs(normal) do
    combined[#combined + 1] = item
  end
  return combined
end

loadFavorites = function(forceReload)
  if not forceReload and type(runtime.cachedList) == 'table' then
    return runtime.cachedList
  end

  local ok, raw = pcall(sf.storage.get, STORAGE_KEY)
  if not ok or type(raw) ~= 'string' or raw == '' then
    runtime.cachedList = {}
    return runtime.cachedList
  end

  local okDec, decoded = pcall(JSON.decode, raw)
  if not okDec or type(decoded) ~= 'table' then
    runtime.cachedList = {}
    return runtime.cachedList
  end

  local normalized = {}
  for i, entry in ipairs(decoded) do
    local norm = normalizeSnippetRecord(entry, i)
    if norm then
      normalized[#normalized + 1] = norm
    end
  end

  runtime.cachedList = sortFavoritesWithPinnedFirst(normalized)
  return runtime.cachedList
end

saveFavorites = function(list)
  local sorted = sortFavoritesWithPinnedFirst(list)
  while #sorted > MAX_ITEMS do
    table.remove(sorted)
  end
  runtime.cachedList = sorted

  local okEnc, encoded = pcall(JSON.encode, sorted)
  if not okEnc or type(encoded) ~= 'string' then
    return false
  end
  local okSet, errSet = pcall(sf.storage.set, STORAGE_KEY, encoded)
  if not okSet then
    sf.log.error('Favorite Text save error: ' .. tostring(errSet))
  end
  return okSet
end

local function findSnippetIndexById(list, id)
  if not id then return nil end
  for i, item in ipairs(list) do
    if item.id == id then
      return i
    end
  end
  return nil
end

local function addFavoriteSnippet(rawText, customTitle, categoryName, pinOnCreate)
  local cleaned = trim(rawText)
  if cleaned == '' then
    playCue('beep')
    say('Nothing to save')
    return false
  end

  local list = loadFavorites(true)
  for _, item in ipairs(list) do
    if item.text == cleaned then
      playCue('beep')
      say('Already in favorites')
      return false
    end
  end

  local title = trim(customTitle or '')
  if title == '' then
    title = makeAutoTitle(cleaned)
  end
  local cat = ensureCategoryExists(categoryName or 'General')

  table.insert(list, 1, {
    id = generateId(),
    title = title,
    text = cleaned,
    category = cat,
    pinned = pinOnCreate == true,
    createdAt = os.time(),
  })

  if saveFavorites(list) then
    playCue('click')
    say('Saved to ' .. cat .. ': ' .. title)
    return true
  else
    playCue('beep')
    say('Could not save favorite')
    return false
  end
end

-- ============================================================================
-- Edit Box Detection & Direct Text Insertion Engine
-- ============================================================================

local function findActiveEditBox()
  local ok1, focusedInput = pcall(sf.screen.inputFocused)
  if ok1 and focusedInput then
    return focusedInput, true
  end

  local ok2, focusedNode = pcall(sf.screen.focused)
  if ok2 and focusedNode and focusedNode.editable then
    return focusedNode, false
  end

  local ok3, editable = pcall(sf.screen.find, { editable = true })
  if ok3 and editable then
    return editable, false
  end

  local ok4, editText = pcall(sf.screen.find, { className = 'EditText' })
  if ok4 and editText then
    return editText, false
  end

  return nil, false
end

local function getEditText(node)
  if not node then return '' end
  local ok, t = pcall(function() return node.text end)
  if ok and type(t) == 'string' then
    return t
  end
  return ''
end

local function isHintOrEmpty(node, currentText)
  if not currentText or currentText == '' then return true end
  if not node then return false end

  local okHint, hint = pcall(function() return node.hint end)
  if okHint and type(hint) == 'string' and hint ~= '' and currentText == hint then
    return true
  end

  local lower = trim(currentText):lower()
  if lower == 'message' or lower == 'type a message' or lower == 'write a message' or lower == 'search' then
    return true
  end

  return false
end

local function buildMergedText(editBox, beforeText, insertStr)
  if isHintOrEmpty(editBox, beforeText) or cfg.insertMode == 'replace' then
    return insertStr, utf8.len(insertStr) or #insertStr
  end

  if cfg.insertMode == 'newline' then
    local joined = beforeText .. '\n' .. insertStr
    return joined, utf8.len(joined) or #joined
  end

  if cfg.insertMode == 'cursor' then
    local selStart = tonumber(editBox.selectionStart) or -1
    local selEnd = tonumber(editBox.selectionEnd) or -1
    local charLen = utf8.len(beforeText) or #beforeText
    if selStart >= 0 and selStart <= charLen then
      if selEnd < selStart or selEnd > charLen then
        selEnd = selStart
      end
      local byteStart = (selStart == 0) and 1 or (utf8.offset(beforeText, selStart + 1) or (#beforeText + 1))
      local byteEnd = (selEnd == 0) and 1 or (utf8.offset(beforeText, selEnd + 1) or (#beforeText + 1))
      local prefix = beforeText:sub(1, byteStart - 1)
      local suffix = beforeText:sub(byteEnd)
      local joined = prefix .. insertStr .. suffix
      local newCursor = selStart + (utf8.len(insertStr) or #insertStr)
      return joined, newCursor
    end
  end

  local appended = beforeText .. insertStr
  return appended, utf8.len(appended) or #appended
end

local function verifyInserted(beforeText, insertStr)
  local node = findActiveEditBox()
  if not node then return false end
  local afterText = getEditText(node)
  if afterText ~= beforeText and afterText:find(insertStr, 1, true) then
    return true
  end
  return false
end

local function runDirectInsert(rawText, explicitEditNode)
  local textToInsert = expandDynamicVariables(rawText)
  if not textToInsert or textToInsert == '' then return end

  local editBox = explicitEditNode
  local isInputFocused = false
  if editBox then
    local okRef, refreshed = pcall(function() return editBox:refresh() end)
    if okRef and refreshed then
      editBox = refreshed
      isInputFocused = (editBox.focused == true)
    else
      editBox = nil
    end
  end

  if not editBox then
    editBox, isInputFocused = findActiveEditBox()
  end

  if not editBox then
    if setClipboard(textToInsert) then
      playCue('click')
      say('Copied to clipboard')
    else
      playCue('beep')
      say('No edit field found')
    end
    return
  end

  if not isInputFocused then
    pcall(function() editBox:click() end)
    sf.sleep(160)
    local updatedBox = findActiveEditBox()
    if updatedBox then
      editBox = updatedBox
    end
  end

  local beforeText = getEditText(editBox)
  local targetText, newCursorPos = buildMergedText(editBox, beforeText, textToInsert)

  if type(editBox.setText) == 'function' then
    local okSet = pcall(function() editBox:setText(targetText) end)
    if okSet then
      sf.sleep(90)
      if verifyInserted(beforeText, textToInsert) then
        if newCursorPos and type(editBox.setSelection) == 'function' then
          pcall(function() editBox:setSelection(newCursorPos) end)
        end
        playCue('click')
        say('Inserted')
        return
      end
    end
  end

  if sf.keys and type(sf.keys.type) == 'function' then
    local okType = pcall(function() sf.keys.type(textToInsert) end)
    if okType then
      sf.sleep(90)
      if verifyInserted(beforeText, textToInsert) then
        playCue('click')
        say('Inserted')
        return
      end
    end
  end

  local previousClip = getClipboard()
  if setClipboard(textToInsert) then
    if type(editBox.perform) == 'function' then
      pcall(function() editBox:perform('paste') end)
      sf.sleep(90)
      if verifyInserted(beforeText, textToInsert) then
        if previousClip ~= '' then
          pcall(sf.clipboard.set, previousClip)
        end
        playCue('click')
        say('Inserted')
        return
      end
    end
    playCue('click')
    say('Copied to clipboard')
  else
    playCue('beep')
    say('Could not insert text')
  end
end

local function scheduleInsertAfterWindowCloses(rawText, explicitEditNode)
  if not rawText or rawText == '' then return end
  sf.setTimeout(function()
    runDirectInsert(rawText, explicitEditNode)
  end, 350)
end

-- ============================================================================
-- Category Actions (Create, Move Up/Down, Rename, Delete)
-- ============================================================================

local function promptCreateNewCategory()
  local entered = sf.ui.prompt('Create New Category', {
    text = '',
    hint = 'Enter category name (e.g. School, Banking, Replies)',
  })
  if not entered then return nil end

  local cleanName = trim(entered)
  if cleanName == '' then
    playCue('beep')
    say('Category name cannot be empty')
    return nil
  end
  if cleanName:lower() == 'all' then
    playCue('beep')
    say('All is reserved')
    return nil
  end

  local cats = loadCategories(true)
  local existingIdx = findCategoryIndex(cats, cleanName)
  if existingIdx then
    local existingName = cats[existingIdx]
    runtime.filterCategory = existingName
    refreshMainWindow()
    say('Category already exists: ' .. existingName)
    return existingName
  end

  cats[#cats + 1] = cleanName
  saveCategories(cats)
  runtime.filterCategory = cleanName
  refreshMainWindow()
  playCue('click')
  say('Created category ' .. cleanName .. ' at position ' .. tostring(#cats) .. ' of ' .. tostring(#cats))
  return cleanName
end

local function moveCategoryByDelta(catName, delta)
  local cats = loadCategories(true)
  local idx = findCategoryIndex(cats, catName)
  if not idx then
    say('Category not found')
    return
  end

  local targetIdx = idx + delta
  if targetIdx < 1 then
    playCue('beep')
    say(cats[idx] .. ' is already at the top')
    return
  elseif targetIdx > #cats then
    playCue('beep')
    say(cats[idx] .. ' is already at the bottom')
    return
  end

  local movedName = cats[idx]
  cats[idx], cats[targetIdx] = cats[targetIdx], cats[idx]
  saveCategories(cats)
  refreshMainWindow()
  playCue('click')
  say('Moved ' .. movedName .. ' to position ' .. tostring(targetIdx) .. ' of ' .. tostring(#cats))
end

local function renameCategoryEntry(catName)
  local cats = loadCategories(true)
  local idx = findCategoryIndex(cats, catName)
  if not idx then
    say('Category not found')
    return
  end

  local oldName = cats[idx]
  local entered = sf.ui.prompt('Rename Category', {
    text = oldName,
    hint = 'Enter new category name',
  })
  if not entered then return end

  local newName = trim(entered)
  if newName == '' or newName:lower() == 'all' then
    playCue('beep')
    say('Invalid category name')
    return
  end

  local dupIdx = findCategoryIndex(cats, newName)
  if dupIdx and dupIdx ~= idx then
    playCue('beep')
    say('A category with that name already exists')
    return
  end

  cats[idx] = newName
  saveCategories(cats)

  local list = loadFavorites(true)
  local changedCount = 0
  for _, item in ipairs(list) do
    if item.category == oldName then
      item.category = newName
      changedCount = changedCount + 1
    end
  end
  if changedCount > 0 then
    saveFavorites(list)
  end

  if runtime.filterCategory == oldName then
    runtime.filterCategory = newName
  end

  refreshMainWindow()
  playCue('click')
  say('Renamed ' .. oldName .. ' to ' .. newName)
end

local function deleteCategoryEntry(catName)
  local cats = loadCategories(true)
  local idx = findCategoryIndex(cats, catName)
  if not idx then
    say('Category not found')
    return
  end

  if #cats <= 1 then
    playCue('beep')
    say('At least one category must remain')
    return
  end

  local targetCat = cats[idx]
  local confirmed = sf.ui.confirm('Delete category "' .. targetCat .. '"? Snippets in it will be moved to General.', {
    title = 'Delete Category',
    ok = 'Delete',
    cancel = 'Cancel',
  })
  if not confirmed then return end

  local fallbackCat = (targetCat == 'General') and 'Uncategorized' or 'General'
  if fallbackCat == 'General' then
    ensureCategoryExists('General')
  else
    ensureCategoryExists('Uncategorized')
  end

  local list = loadFavorites(true)
  local movedCount = 0
  for _, item in ipairs(list) do
    if item.category == targetCat then
      item.category = fallbackCat
      movedCount = movedCount + 1
    end
  end
  if movedCount > 0 then
    saveFavorites(list)
  end

  table.remove(cats, idx)
  saveCategories(cats)

  if runtime.filterCategory == targetCat then
    runtime.filterCategory = 'All'
  end

  refreshMainWindow()
  playCue('beep')
  if movedCount > 0 then
    say('Deleted ' .. targetCat .. ' and moved ' .. tostring(movedCount) .. ' snippets to ' .. fallbackCat)
  else
    say('Deleted category ' .. targetCat)
  end
end

local function handleCategoryRowAction(actionName, catValue)
  if not catValue or catValue == '' then return end

  if actionName == 'Filter by category' then
    runtime.filterCategory = catValue
    refreshMainWindow()
    playCue('click')
    say('Showing category ' .. catValue)
  elseif actionName == 'Create new category' then
    promptCreateNewCategory()
  elseif actionName == 'Move category up' then
    if catValue == 'All' then
      say('All filter stays at the top')
      return
    end
    moveCategoryByDelta(catValue, -1)
  elseif actionName == 'Move category down' then
    if catValue == 'All' then
      say('Select a specific category to move down')
      return
    end
    moveCategoryByDelta(catValue, 1)
  elseif actionName == 'Rename category' then
    if catValue == 'All' then
      say('All filter cannot be renamed')
      return
    end
    renameCategoryEntry(catValue)
  elseif actionName == 'Delete category' then
    if catValue == 'All' then
      say('All filter cannot be deleted')
      return
    end
    deleteCategoryEntry(catValue)
  end
end

openCategoryActionDialog = function(catValue)
  if not catValue or catValue == '' then return end
  local choices = {
    { value = 'Filter by category', label = 'Filter by category: ' .. catValue },
    { value = 'Create new category', label = 'Create new category' },
  }
  if catValue ~= 'All' then
    choices[#choices + 1] = { value = 'Move category up', label = 'Move category up' }
    choices[#choices + 1] = { value = 'Move category down', label = 'Move category down' }
    choices[#choices + 1] = { value = 'Rename category', label = 'Rename category' }
    choices[#choices + 1] = { value = 'Delete category', label = 'Delete category' }
  end

  local picked = sf.ui.choose('Category: ' .. catValue, choices)
  if picked then
    handleCategoryRowAction(picked, catValue)
  end
end

-- ============================================================================
-- Backup & Restore (Clipboard JSON & Shared Storage File API v8)
-- ============================================================================

local function importJsonPayload(rawJson)
  local cleaned = trim(rawJson)
  if cleaned == '' then
    playCue('beep')
    say('No backup data found')
    return
  end

  local okDec, decoded = pcall(JSON.decode, cleaned)
  if not okDec or type(decoded) ~= 'table' then
    playCue('beep')
    say('Invalid JSON backup format')
    return
  end

  local imported = {}
  for i, entry in ipairs(decoded) do
    local norm = normalizeSnippetRecord(entry, i)
    if norm then
      imported[#imported + 1] = norm
    end
  end

  if #imported == 0 then
    playCue('beep')
    say('No valid snippets found in backup')
    return
  end

  local modePick = sf.ui.choose('Import ' .. tostring(#imported) .. ' snippets', {
    { value = 'merge', label = 'Merge with existing favorites' },
    { value = 'replace', label = 'Replace all existing favorites' },
  })
  if not modePick then return end

  if modePick == 'replace' then
    saveFavorites(imported)
    refreshMainWindow()
    playCue('end')
    say('Restored ' .. tostring(#imported) .. ' favorites')
  else
    local existing = loadFavorites(true)
    local seen = {}
    for _, item in ipairs(existing) do
      seen[item.text] = true
    end
    local addedCount = 0
    for _, item in ipairs(imported) do
      if not seen[item.text] then
        existing[#existing + 1] = item
        seen[item.text] = true
        addedCount = addedCount + 1
      end
    end
    saveFavorites(existing)
    refreshMainWindow()
    playCue('end')
    say('Merged ' .. tostring(addedCount) .. ' new favorites')
  end
end

local function exportFavoritesToClipboard()
  local list = loadFavorites(true)
  if #list == 0 then
    playCue('beep')
    say('No favorites to export')
    return
  end
  local okEnc, encoded = pcall(JSON.encode, list)
  if okEnc and type(encoded) == 'string' and setClipboard(encoded) then
    playCue('end')
    say('Copied ' .. tostring(#list) .. ' favorites to clipboard')
  else
    playCue('beep')
    say('Could not copy backup to clipboard')
  end
end

local function importFavoritesFromClipboard()
  local clip = getClipboard()
  if clip == '' then
    local pasted = sf.ui.prompt('Paste Favorite Text JSON', {
      text = '',
      hint = 'Paste saved JSON backup here',
    })
    if not pasted then return end
    clip = pasted
  end
  importJsonPayload(clip)
end

local function exportFavoritesToFile()
  if not sf.files or type(sf.files.write) ~= 'function' then
    playCue('beep')
    say('File storage is not available in this SandFly build')
    return
  end
  local list = loadFavorites(true)
  if #list == 0 then
    playCue('beep')
    say('No favorites to export')
    return
  end
  local okEnc, encoded = pcall(JSON.encode, list)
  if not okEnc or type(encoded) ~= 'string' then
    say('Failed to encode backup')
    return
  end
  local okWrite, errWrite = pcall(sf.files.write, BACKUP_FILE_PATH, encoded)
  if okWrite then
    playCue('end')
    say('Saved backup to ' .. BACKUP_FILE_PATH)
  else
    playCue('beep')
    say('File export failed: ' .. tostring(errWrite))
  end
end

local function importFavoritesFromFile()
  if not sf.files or type(sf.files.read) ~= 'function' then
    playCue('beep')
    say('File storage is not available in this SandFly build')
    return
  end
  local okRead, content = pcall(sf.files.read, BACKUP_FILE_PATH)
  if not okRead then
    playCue('beep')
    say('File import failed: ' .. tostring(content))
    return
  end
  if not content or trim(content) == '' then
    playCue('beep')
    say('Backup file not found at ' .. BACKUP_FILE_PATH)
    return
  end
  importJsonPayload(content)
end

-- ============================================================================
-- Snippet Creation, Editing & Management Dialogs
-- ============================================================================

openSnippetEditorDialog = function(existingItem, prefillText)
  local isEdit = (existingItem ~= nil)
  local cats = loadCategories(false)
  local activeCat = getActiveFilterCategory()
  local startTitle = isEdit and existingItem.title or ''
  local startText = isEdit and existingItem.text or trim(prefillText or '')
  local startCat = isEdit and ensureCategoryExists(existingItem.category)
    or ((activeCat ~= 'All' and findCategoryIndex(cats, activeCat)) and activeCat or cats[1])
  local startPin = isEdit and (existingItem.pinned == true) or false

  local catOptions = {}
  for _, c in ipairs(cats) do
    catOptions[#catOptions + 1] = { value = c, label = c }
  end

  local form = sf.ui.dialog({
    title = isEdit and 'Edit Snippet' or 'New Favorite Snippet',
    items = {
      {
        type = 'edit',
        id = 'snippet_title',
        label = 'Short label (optional)',
        value = startTitle,
        hint = 'Auto-generated from text if left blank',
      },
      {
        type = 'edit',
        id = 'snippet_text',
        label = 'Snippet text (supports {date}, {time}, {day}, {clipboard})',
        value = startText,
        multiline = true,
        hint = 'Enter text to save',
      },
      {
        type = 'list',
        id = 'snippet_category',
        label = 'Category',
        items = catOptions,
        value = startCat,
      },
      {
        type = 'switch',
        id = 'snippet_pinned',
        label = 'Pin to top of list',
        value = startPin,
      },
      {
        type = 'button',
        id = 'btn_save',
        label = isEdit and 'Save changes' or 'Save snippet',
        onClick = function(dlg)
          local vals = dlg:values()
          local newText = trim(vals.snippet_text or '')
          if newText == '' then
            playCue('beep')
            say('Snippet text cannot be empty')
            return
          end
          local newTitle = trim(vals.snippet_title or '')
          if newTitle == '' then
            newTitle = makeAutoTitle(newText)
          end
          local newCat = ensureCategoryExists(vals.snippet_category or cats[1])
          local newPin = vals.snippet_pinned == true

          local list = loadFavorites(true)
          if isEdit then
            local idx = findSnippetIndexById(list, existingItem.id)
            if idx then
              list[idx].title = newTitle
              list[idx].text = newText
              list[idx].category = newCat
              list[idx].pinned = newPin
            end
          else
            table.insert(list, 1, {
              id = generateId(),
              title = newTitle,
              text = newText,
              category = newCat,
              pinned = newPin,
              createdAt = os.time(),
            })
          end

          saveFavorites(list)
          dlg:close()
          refreshMainWindow()
          playCue('click')
          say(isEdit and ('Updated ' .. newTitle) or ('Saved ' .. newTitle .. ' in ' .. newCat))
        end,
      },
      {
        type = 'button',
        id = 'btn_cancel',
        label = 'Cancel',
        close = true,
      },
    },
  })

  form:wait()
end

local function handleSnippetRowAction(actionName, snippetId)
  local list = loadFavorites(true)
  local idx = findSnippetIndexById(list, snippetId)
  if not idx then
    say('Snippet not found')
    return
  end
  local item = list[idx]

  if actionName == 'Insert into edit box' then
    if runtime.mainWindow and not runtime.mainWindow.closed then
      runtime.mainWindow:close()
    end
    scheduleInsertAfterWindowCloses(item.text, nil)
  elseif actionName == 'Copy to clipboard' then
    local expanded = expandDynamicVariables(item.text)
    if setClipboard(expanded) then
      playCue('click')
      say('Copied ' .. item.title)
    else
      playCue('beep')
      say('Could not copy')
    end
  elseif actionName == 'Pin / Unpin' then
    item.pinned = not item.pinned
    saveFavorites(list)
    refreshMainWindow()
    playCue('click')
    say(item.pinned and ('Pinned ' .. item.title) or ('Unpinned ' .. item.title))
  elseif actionName == 'Edit snippet' then
    openSnippetEditorDialog(item, nil)
  elseif actionName == 'Move up' then
    if idx > 1 then
      list[idx], list[idx - 1] = list[idx - 1], list[idx]
      saveFavorites(list)
      refreshMainWindow()
      playCue('click')
      say('Moved up')
    else
      say('Already at the top')
    end
  elseif actionName == 'Move down' then
    if idx < #list then
      list[idx], list[idx + 1] = list[idx + 1], list[idx]
      saveFavorites(list)
      refreshMainWindow()
      playCue('click')
      say('Moved down')
    else
      say('Already at the bottom')
    end
  elseif actionName == 'Share' then
    local expanded = expandDynamicVariables(item.text)
    if sf.system and type(sf.system.share) == 'function' then
      pcall(sf.system.share, expanded, { title = item.title })
    else
      setClipboard(expanded)
      say('Copied to clipboard')
    end
  elseif actionName == 'View full text' then
    local expanded = expandDynamicVariables(item.text)
    sf.ui.text(item.title, expanded)
  elseif actionName == 'Delete' then
    local confirmed = sf.ui.confirm('Delete "' .. item.title .. '"?', {
      title = 'Delete Snippet',
      ok = 'Delete',
      cancel = 'Cancel',
    })
    if confirmed then
      table.remove(list, idx)
      saveFavorites(list)
      refreshMainWindow()
      playCue('beep')
      say('Deleted ' .. item.title)
    end
  end
end

openSnippetActionDialog = function(snippetId)
  local list = loadFavorites(true)
  local idx = findSnippetIndexById(list, snippetId)
  if not idx then return end
  local item = list[idx]

  local choices = {}
  for _, act in ipairs(SNIPPET_ROW_ACTIONS) do
    local label = act
    if act == 'Pin / Unpin' then
      label = item.pinned and 'Unpin from top' or 'Pin to top'
    end
    choices[#choices + 1] = { value = act, label = label }
  end

  local picked = sf.ui.choose(item.title, choices)
  if picked then
    handleSnippetRowAction(picked, snippetId)
  end
end

openToolsDialog = function()
  local list = loadFavorites(true)
  local choices = {
    { value = 'add_new', label = 'Add new snippet' },
    { value = 'new_cat', label = 'Create new category' },
    { value = 'save_clip', label = 'Save current clipboard text' },
    { value = 'export_clip', label = 'Backup all to clipboard (JSON)' },
    { value = 'import_clip', label = 'Restore from clipboard (JSON)' },
    { value = 'export_file', label = 'Export backup to Documents folder' },
    { value = 'import_file', label = 'Import backup from Documents folder' },
    { value = 'insert_mode', label = 'Change insert mode (' .. cfg.insertMode .. ')' },
  }
  if #list > 0 then
    choices[#choices + 1] = { value = 'clear_all', label = 'Delete all favorites (' .. tostring(#list) .. ')' }
  end

  local pick = sf.ui.choose('Favorite Text Tools', choices)
  if not pick then return end

  if pick == 'add_new' then
    openSnippetEditorDialog(nil, '')
  elseif pick == 'new_cat' then
    promptCreateNewCategory()
  elseif pick == 'save_clip' then
    local clip = getClipboard()
    if clip == '' then
      playCue('beep')
      say('Clipboard is empty')
    else
      local activeCat = getActiveFilterCategory()
      openSnippetEditorDialog(nil, clip)
      if activeCat ~= 'All' then
        say('Selected category: ' .. activeCat)
      end
    end
  elseif pick == 'export_clip' then
    exportFavoritesToClipboard()
  elseif pick == 'import_clip' then
    importFavoritesFromClipboard()
  elseif pick == 'export_file' then
    exportFavoritesToFile()
  elseif pick == 'import_file' then
    importFavoritesFromFile()
  elseif pick == 'insert_mode' then
    local modePick = sf.ui.choose('Select insert mode', {
      { value = 'append', label = 'Append to existing text' },
      { value = 'newline', label = 'Append on a new line' },
      { value = 'cursor', label = 'Insert at cursor position' },
      { value = 'replace', label = 'Replace existing text' },
    }, { selected = cfg.insertMode })
    if modePick then
      cfg.insertMode = modePick
      pcall(sf.settings.set, 'insertMode', modePick)
      say('Insert mode set to ' .. modePick)
    end
  elseif pick == 'clear_all' then
    local okConfirm = sf.ui.confirm('Delete all ' .. tostring(#list) .. ' saved favorites? This cannot be undone.', {
      title = 'Clear All Favorites',
      ok = 'Delete All',
      cancel = 'Cancel',
    })
    if okConfirm then
      saveFavorites({})
      refreshMainWindow()
      playCue('beep')
      say('All favorites deleted')
    end
  end
end

-- ============================================================================
-- Main Full-Screen Window (Search, Category Items with Actions & Snippet List)
-- ============================================================================

local function buildCategoryRows()
  local cats = loadCategories(false)
  local activeCat = getActiveFilterCategory()

  local rows = {}
  rows[#rows + 1] = {
    value = 'All',
    label = (activeCat == 'All') and 'All Categories (Active)' or 'All Categories',
  }
  for idx, c in ipairs(cats) do
    local marker = (activeCat == c) and ' [Active]' or ''
    rows[#rows + 1] = {
      value = c,
      label = c .. ' (' .. tostring(idx) .. ' of ' .. tostring(#cats) .. ')' .. marker,
    }
  end
  return rows
end

local function buildFilteredSnippetRows()
  local list, activeCat = getSnippetsForActiveCategory(false)
  local q = trim(runtime.searchQuery):lower()
  local rows = {}

  for _, item in ipairs(list) do
    local matchesQuery = true
    if q ~= '' then
      local inTitle = item.title:lower():find(q, 1, true) ~= nil
      local inText = item.text:lower():find(q, 1, true) ~= nil
      matchesQuery = inTitle or inText
    end

    if matchesQuery then
      local prefix = item.pinned and '[Pinned] ' or ''
      local catTag = (activeCat == 'All') and (' (' .. item.category .. ')') or ''
      local displayLabel = prefix .. item.title .. catTag
      if item.title ~= item.text then
        local preview = item.text:gsub('%s+', ' ')
        if #preview > 60 then
          preview = preview:sub(1, 57) .. '...'
        end
        displayLabel = displayLabel .. ': ' .. preview
      end

      rows[#rows + 1] = {
        value = item.id,
        label = displayLabel,
      }
    end
  end

  local totalAll = #loadFavorites(false)
  return rows, #list, totalAll, activeCat
end

refreshMainWindow = function()
  local w = runtime.mainWindow
  if not w or w.closed then return end
  local catRows = buildCategoryRows()
  local snippetRows, visibleCount, totalAll, activeCat = buildFilteredSnippetRows()
  local titleSuffix = (activeCat ~= 'All')
    and (' - ' .. activeCat .. ' (' .. tostring(visibleCount) .. ')')
    or (' (' .. tostring(totalAll) .. ')')
  pcall(function()
    w:setTitle('Favorite Text' .. titleSuffix)
    w:set('category_list', { items = catRows })
    w:set('snippets_list', { items = snippetRows })
  end)
end

openMainWindow = function()
  if runtime.mainWindow and not runtime.mainWindow.closed then
    pcall(function() runtime.mainWindow:close() end)
  end

  loadCategories(true)
  loadFavorites(true)
  local catRows = buildCategoryRows()
  local snippetRows, visibleCount, totalAll, activeCat = buildFilteredSnippetRows()
  local titleSuffix = (activeCat ~= 'All')
    and (' - ' .. activeCat .. ' (' .. tostring(visibleCount) .. ')')
    or (' (' .. tostring(totalAll) .. ')')

  local thisWin = nil
  local formCfg = {
    title = 'Favorite Text' .. titleSuffix,
    activity = true,
    items = {
      {
        type = 'edit',
        id = 'search',
        label = 'Search snippets',
        value = runtime.searchQuery,
        hint = 'Type to filter by title or text',
        onChange = function(newVal)
          runtime.searchQuery = tostring(newVal or '')
          refreshMainWindow()
        end,
      },
      {
        type = 'items',
        id = 'category_list',
        label = 'Categories',
        items = catRows,
        actions = CATEGORY_ROW_ACTIONS,
        onSelect = function(pickedCat)
          runtime.filterCategory = tostring(pickedCat or 'All')
          refreshMainWindow()
          playCue('click')
          say('Category: ' .. runtime.filterCategory)
        end,
        onLongPress = function(pickedCat)
          openCategoryActionDialog(tostring(pickedCat or 'All'))
        end,
        onAction = function(actionName, pickedCat)
          handleCategoryRowAction(actionName, tostring(pickedCat or 'All'))
        end,
      },
      {
        type = 'items',
        id = 'snippets_list',
        label = 'Saved snippets',
        items = snippetRows,
        empty = 'No matching snippets in this view. Select Add new snippet below.',
        actions = SNIPPET_ROW_ACTIONS,
        onSelect = function(snippetId)
          local list = loadFavorites(false)
          local idx = findSnippetIndexById(list, snippetId)
          if idx then
            local targetText = list[idx].text
            if thisWin and not thisWin.closed then
              thisWin:close()
            end
            scheduleInsertAfterWindowCloses(targetText, nil)
          end
        end,
        onLongPress = function(snippetId)
          openSnippetActionDialog(snippetId)
        end,
        onAction = function(actionName, snippetId)
          handleSnippetRowAction(actionName, snippetId)
        end,
      },
      {
        type = 'button',
        id = 'btn_add',
        label = 'Add new snippet',
        onClick = function()
          openSnippetEditorDialog(nil, '')
        end,
      },
      {
        type = 'button',
        id = 'btn_new_cat',
        label = 'Create new category',
        onClick = function()
          promptCreateNewCategory()
        end,
      },
      {
        type = 'button',
        id = 'btn_clip',
        label = 'Save clipboard',
        onClick = function()
          local active = getActiveFilterCategory()
          local targetCat = (active ~= 'All') and active or 'General'
          addFavoriteSnippet(getClipboard(), nil, targetCat, false)
          refreshMainWindow()
        end,
      },
      {
        type = 'button',
        id = 'btn_tools',
        label = 'More tools & backup',
        onClick = function()
          openToolsDialog()
        end,
      },
    },
    onClose = function()
      if runtime.mainWindow == thisWin then
        runtime.mainWindow = nil
      end
    end,
  }

  local okW, win = pcall(sf.ui.window, formCfg)
  if not okW or not win then
    formCfg.activity = nil
    okW, win = pcall(sf.ui.window, formCfg)
  end

  if okW and win then
    thisWin = win
    runtime.mainWindow = win
  else
    say('Could not open Favorite Text window')
  end
end

local function openQuickInsertDialog(explicitEditNode)
  local list, activeCat = getSnippetsForActiveCategory(true)
  if #list == 0 then
    playCue('beep')
    say(activeCat ~= 'All' and ('No favorites in ' .. activeCat) or 'No favorites saved yet')
    return
  end

  local choices = {}
  for _, item in ipairs(list) do
    local prefix = item.pinned and '[Pinned] ' or ''
    choices[#choices + 1] = {
      value = item.id,
      label = prefix .. item.title,
    }
  end

  local dialogTitle = (activeCat ~= 'All') and ('Insert from ' .. activeCat) or 'Insert or Copy Favorite'
  local pickedId = sf.ui.choose(dialogTitle, choices)
  if not pickedId then return end

  local idx = findSnippetIndexById(list, pickedId)
  if idx then
    scheduleInsertAfterWindowCloses(list[idx].text, explicitEditNode)
  end
end

-- ============================================================================
-- Reading Controls (API v8) & Contextual Actions Hook
-- ============================================================================

sf.onReadingControl('fav_snippets', function(focusedItem)
  if not cfg.enableReadingControl then
    return nil
  end

  local list, activeCat = getSnippetsForActiveCategory(false)
  local isEditable = false
  local focusedText = ''

  if focusedItem then
    isEditable = (focusedItem.editable == true)
    local t = trim(focusedItem.text or '')
    if t == '' then
      t = trim(focusedItem.contentDescription or '')
    end
    focusedText = t
  end

  local actions = {}

  if isEditable then
    for _, item in ipairs(list) do
      local capText = item.text
      local prefix = item.pinned and 'Pinned: ' or ''
      actions[#actions + 1] = {
        title = prefix .. item.title,
        run = function(node)
          runDirectInsert(capText, node)
        end,
      }
    end
    local saveCat = (activeCat ~= 'All') and activeCat or 'General'
    actions[#actions + 1] = {
      title = 'Save clipboard to ' .. saveCat,
      run = function()
        addFavoriteSnippet(getClipboard(), nil, saveCat, false)
      end,
    }
    actions[#actions + 1] = {
      title = 'Open Favorite Text manager',
      run = function()
        openMainWindow()
      end,
    }
  else
    if focusedText ~= '' then
      local saveCat = (activeCat ~= 'All') and activeCat or 'General'
      actions[#actions + 1] = {
        title = 'Save focused text to ' .. saveCat,
        run = function()
          addFavoriteSnippet(focusedText, nil, saveCat, false)
        end,
      }
    end
    actions[#actions + 1] = {
      title = 'Save clipboard to favorites',
      run = function()
        local saveCat = (activeCat ~= 'All') and activeCat or 'General'
        addFavoriteSnippet(getClipboard(), nil, saveCat, false)
      end,
    }
    actions[#actions + 1] = {
      title = 'Open Favorite Text manager',
      run = function()
        openMainWindow()
      end,
    }
    for _, item in ipairs(list) do
      local capText = item.text
      local capTitle = item.title
      actions[#actions + 1] = {
        title = 'Copy: ' .. capTitle,
        run = function()
          local expanded = expandDynamicVariables(capText)
          if setClipboard(expanded) then
            playCue('click')
            say('Copied ' .. capTitle)
          end
        end,
      }
    end
  end

  return actions
end)

sf.onReadingControl('fav_categories', function()
  if not cfg.enableReadingControl then
    return nil
  end

  local cats = loadCategories(false)
  local actions = {
    {
      title = 'All Categories',
      run = function()
        runtime.filterCategory = 'All'
        refreshMainWindow()
        playCue('click')
        say('Filter set to All Categories')
      end,
    },
  }

  for _, c in ipairs(cats) do
    local capCat = c
    actions[#actions + 1] = {
      title = capCat,
      run = function()
        runtime.filterCategory = capCat
        refreshMainWindow()
        playCue('click')
        say('Filter set to ' .. capCat)
      end,
    }
  end

  actions[#actions + 1] = {
    title = 'Create new category',
    run = function()
      promptCreateNewCategory()
    end,
  }

  return actions
end)

sf.onActions(function(focusedItem)
  if not cfg.showInEditActions or not focusedItem or not focusedItem.editable then
    return nil
  end
  return {
    {
      title = 'Insert favorite text...',
      first = true,
      run = function(node)
        openQuickInsertDialog(node)
      end,
    },
  }
end)

-- ============================================================================
-- Settings & Commands Registration
-- ============================================================================

sf.onSettingChange(function(key, value)
  if key == 'insertMode' then
    cfg.insertMode = tostring(value or 'append')
  elseif key == 'expandVariables' or key == 'showInEditActions' or key == 'enableReadingControl' or key == 'soundFeedback' then
    cfg[key] = value ~= false
  end
end)

sf.onCommand('favOpen', function()
  openMainWindow()
end)

sf.onCommand('favQuickInsert', function(event)
  local targetNode = (event and event.node and event.node.editable) and event.node or nil
  openQuickInsertDialog(targetNode)
end)

sf.onCommand('favAddFocused', function(event)
  local node = event and event.node
  if not node then
    local ok, f = pcall(sf.screen.focused)
    if ok then node = f end
  end
  if not node then
    playCue('beep')
    say('No focused item found')
    return
  end
  local txt = trim(node.text or '')
  if txt == '' then
    txt = trim(node.contentDescription or '')
  end
  local activeCat = getActiveFilterCategory()
  local targetCat = (activeCat ~= 'All') and activeCat or 'General'
  addFavoriteSnippet(txt, nil, targetCat, false)
end)

sf.onCommand('favAddClipboard', function()
  local activeCat = getActiveFilterCategory()
  local targetCat = (activeCat ~= 'All') and activeCat or 'General'
  addFavoriteSnippet(getClipboard(), nil, targetCat, false)
end)

sf.onCommand('favAddLastSpoken', function()
  local ok, last = pcall(sf.speech.last)
  if ok and type(last) == 'string' and trim(last) ~= '' then
    local activeCat = getActiveFilterCategory()
    local targetCat = (activeCat ~= 'All') and activeCat or 'General'
    addFavoriteSnippet(last, nil, targetCat, false)
  else
    playCue('beep')
    say('No last spoken phrase found')
  end
end)

sf.onCommand('favAddCustom', function()
  openSnippetEditorDialog(nil, '')
end)

-- Preload cache on script startup
loadCategories(true)
loadFavorites(true)
