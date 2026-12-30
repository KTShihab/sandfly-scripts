-- KTS Expense Manager
-- A SandFly screen reader script by Shihab Kt, written for SandFly script API version 10.
--
-- WHAT IT DOES
-- Keeps a list of expenses and of income, and tells you about both. You can add an
-- expense or an income with an amount, a category or source, a note and a date; list
-- today's or this month's expenses and income; hear totals for expenses, income and the
-- net figure (income minus expenses) for today, this month and all time; hear totals for
-- each category and each source; delete one entry; and clear everything.
--
-- WHAT IS NEW IN VERSION 1.4
-- Backup and restore. Everything the script keeps can be written to a file, shared to
-- another app, or copied to the clipboard, and put back from a file or from the
-- clipboard. Restoring replaces what is on the phone, after asking, so a backup taken
-- before a mistake puts it right.
-- A reminder. At a time you choose, 9 PM unless you change it, the script says "Add
-- today's expenses" with today's figures and vibrates. It can say it every day, or only
-- on a day when nothing has been added yet. A clock alarm can be set for the same time.
-- Both have limits, set out under THE REMINDER below, and they are real limits.
--
-- TWO WAYS TO REACH EVERY OPTION
-- 1. One reading control, titled "KTS Expense Manager", so that is what SandFly says
--    when focus lands on it. Swipe up or down to hear the next or previous option, and
--    double-tap to run the one you are on. It is a reading control with actions (script
--    API version 8), so the whole manager is one item in the reading controls.
--    The four list options carry their figures, such as "Today's expenses, 350 rupees".
--    SandFly asks the script for the list of options each time focus moves, and keeps
--    one answer for an item for about a second, so the figures are read again on the
--    next swipe rather than at the instant something is saved.
--    Double-tapping a list option turns the control into that list: the options become
--    the entries themselves, newest first, one per swipe, and a double-tap opens that
--    entry to edit. The last option of a list is "Back to the menu"; swipe to it and
--    double-tap to leave the list. With Wrap around on, a swipe up from the first entry
--    also reaches it. A list left open for five minutes goes back to the menu by
--    itself, and so does any command run from a gesture.
--    In the Reading controls screen it is listed as "KTS Expense Manager: KTS Expense
--    Manager", because SandFly puts the script name in front of the title there. That
--    doubled name is only in that list; the script cannot set the two names apart.
--    Double-tap before you have swiped, or right after focus moves, activates the
--    focused item instead; that is how SandFly's own Actions control behaves.
-- 2. Gestures. Each option is also a command, so it can be given a gesture, a keyboard
--    shortcut, a custom menu or a SandFly menu item in Commands, under Scripts: pick
--    "KTS Expense Manager: Add expense", choose Gesture, and make the gesture. No
--    gesture is set in the manifest, so this script cannot take one away from another
--    script. "Add expense" and "Expense menu" are in the SandFly menu already.
--
-- WHERE THE DATA IS KEPT
-- In sf.storage, the storage SandFly gives every script. It lasts while the script is
-- installed, across loads, screen-off, restarts and script updates. SandFly keeps up to
-- 524,288 characters of storage for a script, which is several thousand entries; when
-- it is full, saving raises "Storage is full". The user can erase it with Clear stored
-- data on the page of the script.
-- A backup is one JSON text of everything. Written to a file, it goes to Documents/KTS
-- Expense Manager in shared storage, one file for each backup, named with the date and
-- the time. That needs the files permission and All files access for SandFly in Android
-- settings, under Special app access; the Google Play build of SandFly cannot write
-- files at all, so on that build use Share or the clipboard. Sharing opens the Android
-- share sheet, so the backup can be sent to yourself; the clipboard carries it into any
-- note or message.
-- Every entry is stored with a kind, "expense" or "income", in the same 'entries' list.
-- Expenses saved by version 1.1 have no kind, and are read as expenses, so upgrading
-- keeps them.
--
-- THE REMINDER, AND WHAT SANDFLY CAN AND CANNOT DO
-- The SandFly script API has no way to run a script at a set time. A script runs when
-- SandFly loads it, when a command or a hook runs, and in its timers, and its timers run
-- only while it is loaded. So the reminder is a check of the clock every 30 seconds, and
-- it speaks when the time set has come round and it has not spoken that day.
-- It works while SandFly is running. Turn on "Keep running with the screen off" on the
-- page of this script, which this version offers, or the check stops when the screen
-- goes off and the reminder waits until SandFly runs again. After a restart of the
-- phone, or if Android stops SandFly, nothing is said until SandFly is running again;
-- the script then says the reminder late, up to three hours after the time set, so a
-- phone woken at 10:30 PM still says the 9 PM reminder, and one woken at 2 AM does not.
-- For a reminder that rings at the exact time even when SandFly is not running, use "Set
-- a clock alarm for this time" on the Reminder screen. That puts a real alarm in the
-- clock app, and its label is what is heard when it rings. The alarm is one alarm for
-- the next time that hour comes round; in the clock app it can be set to repeat every
-- day, which the script cannot do for it.
--
-- WHAT IS NOT TESTED
-- This file was written from the SandFly scripting guide (docs/scripting.md, API
-- version 10) without a phone running SandFly, so it has not been run on a device. The
-- calls used are all documented in that guide: manifest, readingControls,
-- sf.onReadingControl, commands, sf.onCommand, sf.ui.dialog with a form, sf.ui.choose,
-- sf.ui.confirm, sf.ui.prompt, sf.ui.text, sf.speak, sf.message, sf.storage, sf.files,
-- sf.clipboard, sf.system.share, sf.system.setAlarm, sf.setInterval, sf.vibrate,
-- sf.playTone and json. If anything goes wrong, the Log on the page of the script says
-- where.
--
-- To install: Scripts, Import script, and choose this .lua file. The install dialog
-- lists the permissions: input (the reading control and the commands), dialogs (the
-- forms and questions), speech (what it says), system (the share sheet and the clock
-- alarm), clipboard (the backup on the clipboard) and files (the backup in Documents).
-- After installing, open the page of the script and turn on "Keep running with the
-- screen off", or the reminder speaks only while the screen is on. For a backup to a
-- file, allow All files access for SandFly in Android settings, under Special app
-- access; without it, use Share or the clipboard.

local manifest = {
  id = 'kts.expense-manager',
  name = 'KTS Expense Manager',
  author = 'Shihabudheen K.T',
  version = '1.5',
  description = 'Keeps a list of expenses and income, and tells you what you spent and what came in. Add an expense or an income with an amount, a category or source, a note and a date; hear the entries for today or this month; hear totals, the net figure and the totals of each category; delete one entry, or clear everything. The whole manager works from one reading control, and a daily reminder can say what still has to be added.\n\nFeatures:\n- Add expenses and income, and list today or this month\n- Totals for expenses, income and the net, for today, this month and all time\n- Totals by category and by source\n- Delete an entry, or clear everything\n- Backup and restore with a file or the clipboard\n- A daily reminder at a time you choose',
  minApiVersion = 8,
  testedApiVersion = 10,
  permissions = { 'input', 'dialogs', 'speech', 'system', 'clipboard', 'files' },
  keepLoaded = true,
  readingControls = {
    { id = 'options', title = 'KTS Expense Manager' },
  },
  commands = {
    { id = 'add', title = 'Add expense', menu = true },
    { id = 'income', title = 'Add income' },
    { id = 'today', title = "Today's expenses" },
    { id = 'inc-today', title = "Today's income" },
    { id = 'month', title = "This month's expenses" },
    { id = 'inc-month', title = "This month's income" },
    { id = 'totals', title = 'Totals and net' },
    { id = 'net', title = 'Net only' },
    { id = 'cats', title = 'Category totals' },
    { id = 'del', title = 'Delete an entry' },
    { id = 'clear', title = 'Clear everything' },
    { id = 'menu', title = 'Expense menu', menu = true },
    { id = 'backup', title = 'Back up now' },
    { id = 'restore', title = 'Restore from a backup' },
    { id = 'reminder', title = 'Reminder time' },
  },
}

-- Storage keys: 'entries' (expenses and income together), 'categories' (expense
-- categories), 'income_categories' (income sources), 'next_id', and 'reminder' (the hour
-- and minute to speak, whether it is on, and the date it last spoke).
-- An entry is { id, kind, amount, category, note, date, time }, where kind is 'expense'
-- or 'income', date is YYYY-MM-DD, and amount is a number in rupees.

local DEFAULT_CATEGORIES = { 'Food', 'Travel', 'Bills', 'Shopping', 'Health', 'Education', 'Other' }
local DEFAULT_INCOME = { 'Salary', 'Business', 'Gift', 'Refund', 'Other' }
local MONTHS = { 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec' }

local function load_entries()
  local list = sf.storage.get('entries', nil)
  if type(list) ~= 'table' then
    return {}
  end
  return list
end

local function save_entries(list)
  sf.storage.set('entries', list)
end

-- The categories of expenses, or the sources of income.
local function load_categories(kind)
  local key = kind == 'income' and 'income_categories' or 'categories'
  local defaults = kind == 'income' and DEFAULT_INCOME or DEFAULT_CATEGORIES
  local list = sf.storage.get(key, nil)
  if type(list) ~= 'table' or #list == 0 then
    list = {}
    for i, name in ipairs(defaults) do
      list[i] = name
    end
  end
  return list
end

local function save_categories(kind, list)
  local key = kind == 'income' and 'income_categories' or 'categories'
  sf.storage.set(key, list)
end

local function new_id()
  local id = sf.storage.get('next_id', 1)
  sf.storage.set('next_id', id + 1)
  return id
end

local function trim(text)
  return (tostring(text or ''):gsub('^%s+', ''):gsub('%s+$', ''))
end

local function money(amount)
  local n = tonumber(amount) or 0
  if n == math.floor(n) then
    return string.format('%d', n)
  end
  return string.format('%.2f', n)
end

-- For speech: a minus is said as a word, not as a dash.
local function signed(amount)
  local n = tonumber(amount) or 0
  if n < 0 then
    return 'minus ' .. money(-n)
  end
  return money(n)
end

-- "1 expense" or "3 expenses", "1 income entry" or "2 income entries", and "1 entry" or
-- "3 entries" when no kind is given.
local function count_text(n, kind)
  local singular, plural
  if kind == 'income' then
    singular, plural = 'income entry', 'income entries'
  elseif kind == 'expense' then
    singular, plural = 'expense', 'expenses'
  else
    singular, plural = 'entry', 'entries'
  end
  if n == 1 then
    return '1 ' .. singular
  end
  return n .. ' ' .. plural
end

local function today_iso()
  return os.date('%Y-%m-%d')
end

local function month_prefix()
  return os.date('%Y-%m')
end

-- Reads a date the user typed. Empty, "today" or "t" means today; "yesterday" or "y"
-- means yesterday; YYYY-MM-DD and DD-MM-YYYY (or with / or .) are both accepted,
-- day first, as dates are written in India. Gives nil when it can't read the date.
local function parse_date(text)
  local s = trim(text)
  if s == '' or s == 'today' or s == 't' then
    return today_iso()
  end
  if s == 'yesterday' or s == 'y' then
    return os.date('%Y-%m-%d', os.time() - 86400)
  end
  local y, m, d = s:match('^(%d%d%d%d)%-(%d%d?)%-(%d%d?)$')
  if not y then
    d, m, y = s:match('^(%d%d?)[%-/%.](%d%d?)[%-/%.](%d%d%d%d)$')
  end
  if not y then
    return nil
  end
  y, m, d = tonumber(y), tonumber(m), tonumber(d)
  if m < 1 or m > 12 or d < 1 or d > 31 then
    return nil
  end
  return string.format('%04d-%02d-%02d', y, m, d)
end

local function day_text(date)
  local y, m, d = tostring(date or ''):match('^(%d%d%d%d)-(%d%d)-(%d%d)$')
  if not y then
    return tostring(date or '')
  end
  return tonumber(d) .. ' ' .. (MONTHS[tonumber(m)] or m)
end

-- The line read for one entry, such as "22 Dec, Food, 250 rupees, lunch".
local function entry_text(e)
  local parts = { day_text(e.date), tostring(e.category or 'Other'), money(e.amount) .. ' rupees' }
  local note = trim(e.note)
  if note ~= '' then
    parts[#parts + 1] = note
  end
  return table.concat(parts, ', ')
end

-- The entries of a period ('today', 'month' or 'all'), of one kind, or of both when
-- kind is nil. An entry saved before version 1.2 has no kind and counts as an expense.
local function pick(period, kind)
  local list = load_entries()
  local out = {}
  local day = today_iso()
  local month = month_prefix()
  for _, e in ipairs(list) do
    local date = tostring(e.date or '')
    local in_period = period == 'all'
      or (period == 'today' and date == day)
      or (period == 'month' and date:sub(1, 7) == month)
    local this_kind = e.kind or 'expense'
    if in_period and (kind == nil or this_kind == kind) then
      out[#out + 1] = e
    end
  end
  return out
end

local function total_of(list)
  local sum = 0
  for _, e in ipairs(list) do
    sum = sum + (tonumber(e.amount) or 0)
  end
  return sum
end

-- Gives the spent, the earned, the net, and the counts of expenses and income of a
-- period.
local function totals_for(period)
  local expenses = pick(period, 'expense')
  local income = pick(period, 'income')
  local spent = total_of(expenses)
  local earned = total_of(income)
  return spent, earned, earned - spent, #expenses, #income
end

-- Gives the categories of a list, the largest first, and the amount of each.
local function category_totals(list)
  local sums, order = {}, {}
  for _, e in ipairs(list) do
    local name = tostring(e.category or 'Other')
    if not sums[name] then
      sums[name] = 0
      order[#order + 1] = name
    end
    sums[name] = sums[name] + (tonumber(e.amount) or 0)
  end
  table.sort(order, function(a, b)
    return sums[a] > sums[b]
  end)
  return order, sums
end

local function percent(part, whole)
  if whole <= 0 then
    return 0
  end
  return math.floor(part / whole * 100 + 0.5)
end

-- One line for the menu: what today and this month come to.
local function summary_line()
  local spent1, earned1, net1 = totals_for('today')
  local spent2, earned2, net2 = totals_for('month')
  return 'Today: expenses ' .. money(spent1) .. ', income ' .. money(earned1)
    .. ', net ' .. money(net1) .. '. This month: expenses ' .. money(spent2)
    .. ', income ' .. money(earned2) .. ', net ' .. money(net2)
end

-- THE REMINDER
-- The reminder settings: the hour and the minute to speak, whether it is on, whether it
-- speaks every day or only on a day when nothing has been added, and the date it last
-- spoke, so that it speaks once a day and not once every 30 seconds.

local REMINDER_KEY = 'reminder'

local function load_reminder()
  local stored = sf.storage.get(REMINDER_KEY, nil)
  if type(stored) ~= 'table' then
    stored = {}
  end
  return {
    hour = tonumber(stored.hour) or 21,
    minute = tonumber(stored.minute) or 0,
    on = stored.on ~= false,
    mode = stored.mode == 'empty' and 'empty' or 'always',
    last_fired = stored.last_fired,
  }
end

local function save_reminder(reminder)
  sf.storage.set(REMINDER_KEY, reminder)
end

-- "9 PM", or "9:30 PM".
local function time_text(hour, minute)
  local h = hour % 24
  local suffix = h < 12 and 'AM' or 'PM'
  local h12 = h % 12
  if h12 == 0 then
    h12 = 12
  end
  if minute == 0 then
    return h12 .. ' ' .. suffix
  end
  return string.format('%d:%02d %s', h12, minute, suffix)
end

-- Reads a time the user typed: 21:00, 21.00, 9 pm, 9pm, 9.30 pm, or 9 on its own.
local function parse_time(text)
  local s = trim(text):lower():gsub('%s+', ' ')
  if s == '' then
    return nil
  end
  local suffix = s:match('([ap])m$')
  s = s:gsub('%s*[ap]m$', '')
  local hour, minute = s:match('^(%d%d?)[:%.](%d%d)$')
  if not hour then
    hour = s:match('^(%d%d?)$')
    minute = '0'
  end
  if not hour then
    return nil
  end
  hour, minute = tonumber(hour), tonumber(minute)
  if not hour or not minute or minute > 59 then
    return nil
  end
  if suffix == 'p' and hour < 12 then
    hour = hour + 12
  end
  if suffix == 'a' and hour == 12 then
    hour = 0
  end
  if hour > 23 then
    return nil
  end
  return hour, minute
end

-- The line for the menu, such as "Reminder, 9 PM" or "Reminder, 9:30 PM, off".
local function reminder_title()
  local reminder = load_reminder()
  return 'Reminder, ' .. time_text(reminder.hour, reminder.minute)
    .. (reminder.on and '' or ', off')
end

-- Says the reminder, with what today comes to so far.
local function announce_reminder()
  local spent, earned, net, expense_count, income_count = totals_for('today')
  local text = "Add today's expenses."
  if expense_count + income_count == 0 then
    text = text .. ' Nothing has been added today.'
  else
    text = text .. ' Today so far: expenses ' .. money(spent) .. ', income '
      .. money(earned) .. ', net ' .. signed(net) .. '.'
  end
  sf.vibrate({ 200, 150, 200 })
  sf.playTone(880, 180)
  -- Not interrupting, so a form being read out is not cut off; the vibration and the
  -- tone are what draw attention.
  sf.speak(text)
end

-- Called every 30 seconds while the script runs. It speaks once a day, at the minute
-- set, or late when SandFly was not running at that minute.
local function reminder_tick()
  local reminder = load_reminder()
  if not reminder.on then
    return
  end
  local now = os.time()
  local date = os.date('*t', now)
  local today = os.date('%Y-%m-%d', now)
  if reminder.last_fired == today then
    return
  end
  local due = os.time({
    year = date.year, month = date.month, day = date.day,
    hour = reminder.hour, minute = reminder.minute, sec = 0,
  })
  if now < due then
    return
  end
  reminder.last_fired = today
  save_reminder(reminder)
  if now - due > 3 * 3600 then
    return
  end
  if reminder.mode == 'empty' then
    local _, _, _, expense_count, income_count = totals_for('today')
    if expense_count + income_count > 0 then
      return
    end
  end
  announce_reminder()
end

-- Sets a real alarm in the clock app, whose label is what is heard when it rings.
local function set_clock_alarm(hour, minute)
  local ok, problem = pcall(function()
    return sf.system.setAlarm(hour, minute, "Add today's expenses")
  end)
  if not ok then
    sf.message('The alarm could not be set: ' .. tostring(problem))
    return
  end
  sf.message('Clock alarm set for ' .. time_text(hour, minute)
    .. '. In the clock app, open that alarm and set Repeat to every day, or it rings only once.')
end

-- The Reminder screen: the time, on or off, every day or only when nothing has been
-- added, and the clock alarm.
local function reminder_form()
  local reminder = load_reminder()
  local was_on = reminder.on
  local form = sf.ui.dialog({
    title = 'Reminder',
    items = {
      { type = 'edit', id = 'time', label = 'Time of the reminder',
        value = string.format('%02d:%02d', reminder.hour, reminder.minute),
        hint = 'For example 21:00 or 9 pm' },
      { type = 'list', id = 'on', label = 'Reminder',
        items = { { value = 'on', label = 'On' }, { value = 'off', label = 'Off' } },
        value = reminder.on and 'on' or 'off' },
      { type = 'list', id = 'mode', label = 'Say it',
        items = {
          { value = 'always', label = 'Every day' },
          { value = 'empty', label = 'Only when nothing has been added that day' },
        },
        value = reminder.mode },
      { type = 'button', id = 'save', label = 'Save', close = true },
      { type = 'button', id = 'alarm', label = 'Set a clock alarm for this time', onClick = function(f)
        local hour, minute = parse_time(f:get('time'))
        if not hour then
          sf.message('I could not read that time. Write it as 21:00 or 9 pm')
          return
        end
        set_clock_alarm(hour, minute)
      end },
    },
  })
  local values = form:wait()
  if not values then
    return
  end
  local hour, minute = parse_time(values.time)
  if not hour then
    sf.message('I could not read that time, so nothing was changed. Write it as 21:00 or 9 pm')
    return
  end
  local changed = load_reminder()
  changed.hour = hour
  changed.minute = minute
  changed.on = values.on ~= 'off'
  changed.mode = values.mode == 'empty' and 'empty' or 'always'
  if changed.hour ~= reminder.hour or changed.minute ~= reminder.minute then
    -- A new time can speak again today, when it has not come round yet.
    local now = os.time()
    local date = os.date('*t', now)
    local due = os.time({
      year = date.year, month = date.month, day = date.day,
      hour = hour, minute = minute, sec = 0,
    })
    if due > now then
      changed.last_fired = nil
    end
  end
  save_reminder(changed)
  if not changed.on then
    sf.message('The reminder is off')
    return
  end
  sf.message('Reminder set for ' .. time_text(hour, minute) .. ', '
    .. (changed.mode == 'empty' and 'only when nothing has been added that day' or 'every day'))
  if not was_on then
    if sf.ui.confirm('Set a clock alarm for ' .. time_text(hour, minute)
      .. ' as well? It rings even when SandFly is not running.', { ok = 'Set the alarm' }) then
      set_clock_alarm(hour, minute)
    end
  end
end

-- BACKUP AND RESTORE
-- The whole of the data as one JSON text: the entries, both lists of categories, the
-- next id and the reminder. A file in shared storage, the share sheet or the clipboard,
-- and a restore from a file or from the clipboard.

local BACKUP_FOLDER = 'Documents/KTS Expense Manager'

local function backup_record()
  return {
    app = 'kts-expense-manager',
    version = manifest.version,
    saved = os.date('%Y-%m-%d %H:%M'),
    entries = load_entries(),
    categories = load_categories('expense'),
    income_categories = load_categories('income'),
    next_id = sf.storage.get('next_id', nil),
    reminder = load_reminder(),
  }
end

local function backup_text()
  local ok, text = pcall(json.encode, backup_record())
  if not ok then
    return nil, tostring(text)
  end
  return text
end

local function backup_to_file()
  if type(sf.files) ~= 'table' then
    sf.message('This build of SandFly cannot write files. Share the backup, or copy it to the clipboard, instead')
    return
  end
  local text, problem = backup_text()
  if not text then
    sf.message('The backup could not be made: ' .. tostring(problem))
    return
  end
  local path = BACKUP_FOLDER .. '/kts-expense-' .. os.date('%Y-%m-%d-%H%M') .. '.json'
  local ok, error_text = pcall(function()
    return sf.files.write(path, text)
  end)
  if not ok then
    sf.message('The file could not be written. SandFly needs All files access for that, in Android settings under Special app access. ' .. tostring(error_text))
    return
  end
  sf.message('Backed up ' .. count_text(#load_entries(), 'entry') .. ' to ' .. path)
end

local function backup_share()
  local text, problem = backup_text()
  if not text then
    sf.message('The backup could not be made: ' .. tostring(problem))
    return
  end
  local ok, error_text = pcall(function()
    return sf.system.share(text, { title = 'KTS Expense Manager backup' })
  end)
  if not ok then
    sf.message('The share sheet could not open: ' .. tostring(error_text))
    return
  end
  sf.message('The share sheet is open. Send the backup to yourself, in a message or an email')
end

local function backup_clipboard()
  if type(sf.clipboard) ~= 'table' then
    sf.message('This build of SandFly cannot use the clipboard')
    return
  end
  local text, problem = backup_text()
  if not text then
    sf.message('The backup could not be made: ' .. tostring(problem))
    return
  end
  local ok, error_text = pcall(function()
    return sf.clipboard.set(text)
  end)
  if not ok then
    sf.message('The clipboard could not be written: ' .. tostring(error_text))
    return
  end
  sf.message('The backup is on the clipboard. Paste it somewhere safe, such as a note or a message to yourself')
end

local function backup_menu()
  local choice = sf.ui.choose('Back up now', {
    { value = 'file', label = 'To a file in Documents, KTS Expense Manager' },
    { value = 'share', label = 'Share it, to send to yourself' },
    { value = 'clipboard', label = 'Copy it to the clipboard' },
  })
  if choice == 'file' then
    backup_to_file()
  elseif choice == 'share' then
    backup_share()
  elseif choice == 'clipboard' then
    backup_clipboard()
  end
end

-- Puts a backup back, in place of everything on the phone now, after asking. A text that
-- cannot be read, or that is not a backup of this script, changes nothing.
local function restore_backup(data)
  if type(data) ~= 'table' or type(data.entries) ~= 'table' then
    sf.message('That is not a KTS Expense Manager backup, so nothing was changed')
    return
  end
  local count = #data.entries
  local when = tostring(data.saved or 'an unknown date')
  local now = #load_entries()
  if not sf.ui.confirm('Replace the ' .. count_text(now, 'entry') .. ' on this phone with the '
    .. count_text(count, 'entry') .. ' of the backup from ' .. when .. '?',
    { ok = 'Restore' }) then
    return
  end
  sf.storage.set('entries', data.entries)
  if type(data.categories) == 'table' then
    sf.storage.set('categories', data.categories)
  end
  if type(data.income_categories) == 'table' then
    sf.storage.set('income_categories', data.income_categories)
  end
  local next_id = tonumber(data.next_id)
  if not next_id then
    next_id = 1
    for _, e in ipairs(data.entries) do
      local id = tonumber(e.id)
      if id and id >= next_id then
        next_id = id + 1
      end
    end
  end
  sf.storage.set('next_id', next_id)
  if type(data.reminder) == 'table' then
    sf.storage.set(REMINDER_KEY, data.reminder)
  end
  sf.message('Restored ' .. count_text(count, 'entry') .. ' from ' .. when)
end

local function restore_text(text)
  local ok, data = pcall(json.decode, text)
  if not ok then
    sf.message('That could not be read as a backup: ' .. tostring(data))
    return
  end
  restore_backup(data)
end

local function restore_from_file()
  if type(sf.files) ~= 'table' then
    sf.message('This build of SandFly cannot read files. Restore from the clipboard instead')
    return
  end
  local ok, listing = pcall(function()
    return sf.files.list(BACKUP_FOLDER)
  end)
  if not ok then
    sf.message('The folder could not be read. SandFly needs All files access for that, in Android settings under Special app access. ' .. tostring(listing))
    return
  end
  if not listing then
    sf.message('There is no folder at ' .. BACKUP_FOLDER .. ' yet')
    return
  end
  local files = {}
  for _, file in ipairs(listing) do
    if not file.folder and tostring(file.name):lower():match('%.json$') then
      files[#files + 1] = file
    end
  end
  if #files == 0 then
    sf.message('There are no backup files in ' .. BACKUP_FOLDER)
    return
  end
  table.sort(files, function(a, b)
    return (tonumber(a.modified) or 0) > (tonumber(b.modified) or 0)
  end)
  local options = {}
  for _, file in ipairs(files) do
    options[#options + 1] = {
      value = file.name,
      label = os.date('%d %b, %H:%M', tonumber(file.modified) or 0) .. ', ' .. tostring(file.name),
    }
  end
  local name = sf.ui.choose('Restore from a backup file', options)
  if not name then
    return
  end
  local ok2, text = pcall(function()
    return sf.files.read(BACKUP_FOLDER .. '/' .. name)
  end)
  if not ok2 or not text then
    sf.message('That file could not be read')
    return
  end
  restore_text(text)
end

local function restore_from_clipboard()
  if type(sf.clipboard) ~= 'table' then
    sf.message('This build of SandFly cannot read the clipboard')
    return
  end
  local ok, text = pcall(function()
    return sf.clipboard.get()
  end)
  if not ok then
    sf.message('The clipboard could not be read: ' .. tostring(text))
    return
  end
  if not text or trim(text) == '' then
    sf.message('The clipboard is empty. Copy a backup first')
    return
  end
  restore_text(text)
end

local function restore_menu()
  local choice = sf.ui.choose('Restore from', {
    { value = 'file', label = 'A backup file in Documents' },
    { value = 'clipboard', label = 'The clipboard' },
  })
  if choice == 'file' then
    restore_from_file()
  elseif choice == 'clipboard' then
    restore_from_clipboard()
  end
end

-- The reminder is checked every 30 seconds while the script runs. With "Keep running
-- with the screen off" on, that includes the screen being off.
sf.setInterval(function()
  local ok, problem = pcall(reminder_tick)
  if not ok then
    print('Reminder check failed: ' .. tostring(problem))
  end
end, 30000)

-- Asks for the amount, category or source, note and date in one form, then saves the
-- entry as an expense or as income.
local function add_entry(kind)
  local is_income = kind == 'income'
  local categories = load_categories(kind)
  local options = {}
  for i, name in ipairs(categories) do
    options[i] = { value = name, label = name }
  end
  local form = sf.ui.dialog({
    title = is_income and 'Add income' or 'Add expense',
    items = {
      { type = 'edit', id = 'amount', label = 'Amount in rupees', number = true, hint = 'For example 250' },
      { type = 'list', id = 'category', label = is_income and 'Source' or 'Category',
        items = options, value = categories[1] },
      { type = 'edit', id = 'note', label = 'Note', hint = is_income and 'Where it came from' or 'What it was for' },
      { type = 'edit', id = 'date', label = 'Date', value = today_iso(),
        hint = 'YYYY-MM-DD or DD-MM-YYYY, or today or yesterday' },
      { type = 'button', id = 'save', label = 'Save', close = true },
    },
  })
  local values = form:wait()
  if not values then
    return
  end
  local amount_text = tostring(values.amount or ''):gsub('[^%d%.]', '')
  local amount = tonumber(amount_text)
  if not amount or amount <= 0 then
    sf.message('No amount was entered, so nothing was saved')
    return
  end
  local date = parse_date(values.date)
  if not date then
    sf.message('I could not read that date, so nothing was saved. Write it as YYYY-MM-DD or DD-MM-YYYY')
    return
  end
  local list = load_entries()
  local entry = {
    id = new_id(),
    kind = kind,
    amount = amount,
    category = tostring(values.category or 'Other'),
    note = trim(values.note),
    date = date,
    time = os.time(),
  }
  list[#list + 1] = entry
  save_entries(list)
  local spent, earned, net = totals_for('today')
  sf.message('Saved ' .. entry_text(entry) .. '. Today: expenses ' .. money(spent)
    .. ', income ' .. money(earned) .. ', net ' .. money(net))
end

-- Adds a category to the list of expense categories, or a source to the income list.
local function add_category(kind)
  local is_income = kind == 'income'
  local name = sf.ui.prompt(is_income and 'New income source' or 'New expense category', {
    hint = is_income and 'For example Freelance' or 'For example Rent',
  })
  if not name then
    return
  end
  name = trim(name)
  if name == '' then
    return
  end
  local categories = load_categories(kind)
  for _, existing in ipairs(categories) do
    if existing:lower() == name:lower() then
      sf.message(name .. ' is already in the list')
      return
    end
  end
  categories[#categories + 1] = name
  save_categories(kind, categories)
  sf.message('Added ' .. name)
end

-- Asks which list the new category belongs to, then adds it.
local function add_category_menu()
  local kind = sf.ui.choose('Add a category', {
    { value = 'expense', label = 'An expense category' },
    { value = 'income', label = 'An income source' },
  })
  if kind then
    add_category(kind)
  end
end

-- The name of a list, such as "Today's expenses" or "This month's income".
local function list_title(period, kind)
  local when = period == 'today' and "Today's" or "This month's"
  return when .. (kind == 'income' and ' income' or ' expenses')
end

-- Lists the expenses or the income of a period in a window that can be read line by line.
local function show_list(period, kind)
  local list = pick(period, kind)
  if #list == 0 then
    local when = period == 'today' and ' today' or ' this month'
    sf.message('No ' .. (kind == 'income' and 'income' or 'expenses') .. when)
    return
  end
  local lines = {}
  for i, e in ipairs(list) do
    lines[i] = entry_text(e)
  end
  lines[#lines + 1] = 'Total: ' .. money(total_of(list)) .. ' rupees in '
    .. count_text(#list, kind == 'income' and 'income' or 'expense')
  sf.ui.text(list_title(period, kind), table.concat(lines, '\n'))
end

-- Says expenses, income and net for today, this month and all time.
local function show_totals()
  local parts = {}
  for _, period in ipairs({ 'today', 'month', 'all' }) do
    local spent, earned, net, expense_count, income_count = totals_for(period)
    local when = period == 'today' and 'Today' or (period == 'month' and 'This month' or 'All time')
    parts[#parts + 1] = when .. ': expenses ' .. money(spent) .. ' in '
      .. count_text(expense_count, 'expense') .. ', income ' .. money(earned) .. ' in '
      .. count_text(income_count, 'income') .. ', net ' .. signed(net) .. '.'
  end
  sf.speak(table.concat(parts, ' '), { interrupt = true })
end

-- Says only the net figure, income minus expenses, for the three periods.
local function show_net()
  local parts = {}
  for _, period in ipairs({ 'today', 'month', 'all' }) do
    local _, _, net = totals_for(period)
    local when = period == 'today' and 'Today' or (period == 'month' and 'This month' or 'All time')
    parts[#parts + 1] = when .. ' ' .. signed(net) .. ' rupees.'
  end
  sf.speak(table.concat(parts, ' '), { interrupt = true })
end

-- Shows expenses by category and income by source, apart, for the period chosen.
local function show_categories()
  local period = sf.ui.choose('Category totals', {
    { value = 'month', label = 'This month' },
    { value = 'today', label = 'Today' },
    { value = 'all', label = 'All time' },
  })
  if not period then
    return
  end
  local expenses = pick(period, 'expense')
  local income = pick(period, 'income')
  if #expenses == 0 and #income == 0 then
    sf.message('No expenses or income for that period')
    return
  end
  local spent = total_of(expenses)
  local earned = total_of(income)
  local lines = {}
  lines[#lines + 1] = 'Expenses, ' .. money(spent) .. ' rupees'
  local order, sums = category_totals(expenses)
  for _, name in ipairs(order) do
    lines[#lines + 1] = '  ' .. name .. ': ' .. money(sums[name]) .. ' rupees, '
      .. percent(sums[name], spent) .. ' percent'
  end
  lines[#lines + 1] = 'Income, ' .. money(earned) .. ' rupees'
  local income_order, income_sums = category_totals(income)
  for _, name in ipairs(income_order) do
    lines[#lines + 1] = '  ' .. name .. ': ' .. money(income_sums[name]) .. ' rupees, '
      .. percent(income_sums[name], earned) .. ' percent'
  end
  lines[#lines + 1] = 'Net: ' .. money(earned - spent) .. ' rupees'
  sf.ui.text('Category totals', table.concat(lines, '\n'))
end

-- Deletes one entry, expense or income, chosen from the newest first.
local function delete_entry()
  local list = load_entries()
  if #list == 0 then
    sf.message('There is nothing to delete')
    return
  end
  local options = {}
  for i = #list, 1, -1 do
    local e = list[i]
    local prefix = (e.kind == 'income') and 'Income: ' or 'Expense: '
    options[#options + 1] = { value = tostring(e.id), label = prefix .. entry_text(e) }
  end
  local chosen = sf.ui.choose('Delete an entry', options)
  if not chosen then
    return
  end
  for i = #list, 1, -1 do
    if tostring(list[i].id) == tostring(chosen) then
      local e = list[i]
      if sf.ui.confirm('Delete ' .. entry_text(e) .. '?', { ok = 'Delete' }) then
        table.remove(list, i)
        save_entries(list)
        local spent, earned, net = totals_for('month')
        sf.message('Deleted. This month: expenses ' .. money(spent) .. ', income '
          .. money(earned) .. ', net ' .. money(net))
      end
      return
    end
  end
end

-- Deletes every entry, expenses and income, after asking.
local function clear_entries()
  local list = load_entries()
  if #list == 0 then
    sf.message('There is nothing to clear')
    return
  end
  if sf.ui.confirm('Delete all ' .. count_text(#list, 'entry') .. '? This cannot be undone.',
    { ok = 'Delete all' }) then
    sf.storage.set('entries', {})
    sf.storage.remove('next_id')
    sf.message('Everything deleted')
  end
end

-- One window with every option in it, for when you would rather not swipe.
local function open_menu()
  sf.ui.dialog({
    title = 'Expense menu',
    items = {
      { type = 'heading', id = 'summary', label = summary_line() },
      { type = 'button', id = 'add', label = 'Add expense', onClick = function() add_entry('expense') end },
      { type = 'button', id = 'income', label = 'Add income', onClick = function() add_entry('income') end },
      { type = 'button', id = 'today', label = "Today's expenses", onClick = function() show_list('today', 'expense') end },
      { type = 'button', id = 'inc-today', label = "Today's income", onClick = function() show_list('today', 'income') end },
      { type = 'button', id = 'month', label = "This month's expenses", onClick = function() show_list('month', 'expense') end },
      { type = 'button', id = 'inc-month', label = "This month's income", onClick = function() show_list('month', 'income') end },
      { type = 'button', id = 'totals', label = 'Totals and net', onClick = function() show_totals() end },
      { type = 'button', id = 'net', label = 'Net only', onClick = function() show_net() end },
      { type = 'button', id = 'cats', label = 'Category totals', onClick = function() show_categories() end },
      { type = 'button', id = 'del', label = 'Delete an entry', onClick = function() delete_entry() end },
      { type = 'button', id = 'clear', label = 'Clear everything', onClick = function() clear_entries() end },
      { type = 'button', id = 'newcat', label = 'Add a category', onClick = function() add_category_menu() end },
      { type = 'button', id = 'backup', label = 'Back up now', onClick = function() backup_menu() end },
      { type = 'button', id = 'restore', label = 'Restore from a backup', onClick = function() restore_menu() end },
      { type = 'button', id = 'reminder', label = 'Reminder', onClick = function() reminder_form() end },
    },
  })
end

-- What the reading control is showing: the menu, or one list of entries.
local view = { mode = 'menu' }

local function find_entry(list, id)
  for i, e in ipairs(list) do
    if tostring(e.id) == tostring(id) then
      return e, i
    end
  end
end

-- Turns the control into one list of entries.
local function open_list(kind, period)
  local list = pick(period, kind)
  if #list == 0 then
    local when = period == 'today' and ' today' or ' this month'
    sf.message('No ' .. (kind == 'income' and 'income' or 'expenses') .. when)
    return
  end
  view = { mode = 'list', kind = kind, period = period, entered_at = os.time() }
end

-- The options of the menu, with the live figures of the four lists in their names.
-- SandFly calls this again whenever focus moves, so the figures are current.
local function menu_actions()
  local spent_today, earned_today = totals_for('today')
  local spent_month, earned_month = totals_for('month')
  return {
    { title = 'Add expense', run = function() add_entry('expense') end },
    { title = 'Add income', run = function() add_entry('income') end },
    { title = "Today's expenses, " .. money(spent_today) .. ' rupees',
      run = function() open_list('expense', 'today') end },
    { title = "Today's income, " .. money(earned_today) .. ' rupees',
      run = function() open_list('income', 'today') end },
    { title = "This month's expenses, " .. money(spent_month) .. ' rupees',
      run = function() open_list('expense', 'month') end },
    { title = "This month's income, " .. money(earned_month) .. ' rupees',
      run = function() open_list('income', 'month') end },
    { title = 'Totals and net', run = function() show_totals() end },
    { title = 'Net only', run = function() show_net() end },
    { title = 'Category totals', run = function() show_categories() end },
    { title = 'Delete an entry', run = function() delete_entry() end },
    { title = 'Clear everything', run = function() clear_entries() end },
    { title = 'Add a category', run = function() add_category_menu() end },
    { title = 'Back up now', run = function() backup_menu() end },
    { title = 'Restore from a backup', run = function() restore_menu() end },
    { title = reminder_title(), run = function() reminder_form() end },
  }
end

-- Declared here so that the list below can call it.
local edit_entry

-- The entries of the open list, newest first, then the way back. At most 200 are
-- listed, which keeps the answer inside the 50 milliseconds a reading control has.
local function list_actions()
  local list = pick(view.period, view.kind)
  local actions = {}
  local count = 0
  for i = #list, 1, -1 do
    local entry = list[i]
    actions[#actions + 1] = {
      title = entry_text(entry),
      run = function() edit_entry(entry.id) end,
    }
    count = count + 1
    if count >= 200 then
      break
    end
  end
  actions[#actions + 1] = {
    title = 'Back to the menu',
    run = function() view = { mode = 'menu' } end,
  }
  return actions
end

-- Opens one entry for changing, and offers to delete it. Amount, category or source,
-- note and date can all change, so a second expense on the same thing is a change to
-- the first one.
edit_entry = function(id)
  local list = load_entries()
  local entry = find_entry(list, id)
  if not entry then
    sf.message('That entry is no longer there')
    return
  end
  local kind = entry.kind or 'expense'
  local is_income = kind == 'income'
  local categories = load_categories(kind)
  local options, seen = {}, {}
  for _, name in ipairs(categories) do
    options[#options + 1] = { value = name, label = name }
    seen[name] = true
  end
  local current_category = tostring(entry.category or 'Other')
  if not seen[current_category] then
    options[#options + 1] = { value = current_category, label = current_category }
  end
  local deleted = false
  local form = sf.ui.dialog({
    title = is_income and 'Edit income' or 'Edit expense',
    items = {
      { type = 'edit', id = 'amount', label = 'Amount in rupees', number = true,
        value = money(entry.amount) },
      { type = 'list', id = 'category', label = is_income and 'Source' or 'Category',
        items = options, value = current_category },
      { type = 'edit', id = 'note', label = 'Note', value = trim(entry.note) },
      { type = 'edit', id = 'date', label = 'Date', value = tostring(entry.date or ''),
        hint = 'YYYY-MM-DD or DD-MM-YYYY, or today or yesterday' },
      { type = 'button', id = 'save', label = 'Save changes', close = true },
      { type = 'button', id = 'delete', label = 'Delete this entry', onClick = function(f)
        if sf.ui.confirm('Delete ' .. entry_text(entry) .. '?', { ok = 'Delete' }) then
          local current = load_entries()
          local _, at = find_entry(current, id)
          if at then
            table.remove(current, at)
            save_entries(current)
          end
          deleted = true
          sf.message('Deleted')
          f:close()
        end
      end },
    },
  })
  local values = form:wait()
  if deleted or not values then
    return
  end
  local amount = tonumber((tostring(values.amount or ''):gsub('[^%d%.]', '')))
  if not amount or amount <= 0 then
    sf.message('No amount was entered, so nothing was changed')
    return
  end
  local date = parse_date(values.date)
  if not date then
    sf.message('I could not read that date, so nothing was changed')
    return
  end
  local current = load_entries()
  local saved = find_entry(current, id)
  if not saved then
    sf.message('That entry is no longer there')
    return
  end
  saved.amount = amount
  saved.category = tostring(values.category or 'Other')
  saved.note = trim(values.note)
  saved.date = date
  saved.time = os.time()
  save_entries(current)
  sf.message('Saved ' .. entry_text(saved))
end

-- Every command puts the control back to the menu first, so a gesture never leaves it
-- showing an old list.
local function command(fn)
  return function()
    view = { mode = 'menu' }
    fn()
  end
end

-- The commands. Each runs from a gesture, keyboard shortcut, menu item or custom
-- reading control assigned to it in Commands, under Scripts.
sf.onCommand('add', command(function() add_entry('expense') end))
sf.onCommand('income', command(function() add_entry('income') end))
sf.onCommand('today', command(function() show_list('today', 'expense') end))
sf.onCommand('inc-today', command(function() show_list('today', 'income') end))
sf.onCommand('month', command(function() show_list('month', 'expense') end))
sf.onCommand('inc-month', command(function() show_list('month', 'income') end))
sf.onCommand('totals', command(function() show_totals() end))
sf.onCommand('net', command(function() show_net() end))
sf.onCommand('cats', command(function() show_categories() end))
sf.onCommand('del', command(function() delete_entry() end))
sf.onCommand('clear', command(function() clear_entries() end))
sf.onCommand('menu', command(function() open_menu() end))
sf.onCommand('backup', command(function() backup_menu() end))
sf.onCommand('restore', command(function() restore_menu() end))
sf.onCommand('reminder', command(function() reminder_form() end))

-- The one reading control. SandFly says its title, "KTS Expense Manager", when focus
-- lands on it. Swiping down or up with it selected says the next or previous option,
-- and double-tap runs the option last said. This function answers at once and cannot
-- wait, so it only builds the list; each run function is called as a task, where a form
-- or a question may wait for the answer.
-- SandFly asks for this list again whenever focus moves and keeps one answer for an
-- item for about a second, so the figures in the names are read again on the next
-- swipe, and the options of a list appear once the answer is asked for again.
sf.onReadingControl('options', function()
  if view.mode == 'list' and os.time() - (view.entered_at or 0) > 300 then
    view = { mode = 'menu' }
  end
  if view.mode == 'list' then
    return list_actions()
  end
  return menu_actions()
end)
