local manifest = {
  id = 'nekogram.voice.helper',
  name = 'Accessible Nekogram',
  author = 'Shihabudheen K.T',
  version = '1.2',
  minApiVersion = 7,
  testedApiVersion = 10,
  description = 'Accessibility fixes for Nekogram, the Telegram app. A message reads as one item, because the Open Voice Transcription button is taken out of it and offered in the Actions menu. Voice messages can be recorded and sent without finding that button, and messages can be selected and acted on together.\n\nFeatures:\n- Open Voice Transcription in the Actions menu of a message, hidden inside it\n- Record or send a voice message, pause or resume it, cancel or delete it\n- Reply, forward, share and delete the selected messages\n- A command for each of these, to put on a gesture or in the Actions menu',
  apps = { 'tw.nekomimi.nekogram' },
  permissions = { 'screen', 'actions', 'speech', 'input' },
  rules = {
    {
      match = { className = 'Button', text = 'Open Voice Transcription' },
      hide = true,
    },
    {
      match = {
        className = 'ViewGroup',
        has = { className = 'Button', text = 'Open Voice Transcription' },
        hasDepth = 1,
      },
      actions = {
        {
          title = 'Open Voice Transcription',
          click = { className = 'Button', text = 'Open Voice Transcription' },
        },
      },
    },
  },
  commands = {
    { id = 'record_or_send', title = 'Record or send voice message', overKeyboard = true },
    { id = 'pause_or_resume', title = 'Pause or resume recording', overKeyboard = true },
    { id = 'cancel_or_delete', title = 'Cancel or delete recording', overKeyboard = true },
    { id = 'selection_reply', title = 'Reply to selected message', overKeyboard = true },
    { id = 'selection_forward', title = 'Forward selected messages', overKeyboard = true },
    { id = 'selection_share', title = 'Share selected messages', overKeyboard = true },
    { id = 'selection_delete', title = 'Delete selected messages', overKeyboard = true },
  },
}

local function activate_item(item)
  if not item then
    return false
  end
  if item.clickable then
    if item:click() then
      return true
    end
  end
  local ok, tapped = pcall(function()
    return item:tap()
  end)
  if ok and tapped then
    return true
  end
  return item:click() == true
end

local function activate_clickable_or_parent(item)
  if not item then
    return false
  end
  local current = item
  for _ = 1, 3 do
    if current.clickable then
      return activate_item(current)
    end
    local parent = current:parent()
    if not parent then
      break
    end
    current = parent
  end
  return activate_item(item)
end

local function start_locked_recording(record_btn)
  local b = record_btn.bounds
  if not b then
    return false
  end
  local cx = math.floor((b.left + b.right) / 2)
  local cy = math.floor((b.top + b.bottom) / 2)
  local info = sf.device.info()
  local screen_h = (info and info.screen and info.screen.height) or 2400
  local slide_distance = math.floor(screen_h * 0.35)
  local target_y = math.max(50, cy - slide_distance)

  local swiped = sf.touch.swipe(cx, cy, cx, target_y, 700)
  if not swiped then
    return false
  end

  local pause_btn = sf.screen.waitFor({ text = 'Pause', visible = true }, 1500, 150)
  return pause_btn ~= nil
end

sf.onCommand('record_or_send', function()
  -- State 1: Actively recording (Pause button is visible)
  local pause_btn = sf.screen.find({ text = 'Pause', visible = true })
  if pause_btn then
    local send_btn = sf.screen.find({ text = 'Send', visible = true })
    if activate_item(send_btn) then
      sf.speak('Voice message sent', { interrupt = true })
    else
      sf.speak('Send button not found', { interrupt = true })
    end
    return
  end

  -- State 2: Recording is paused (Resume button is visible)
  local resume_btn = sf.screen.find({ text = 'Resume', visible = true })
  if resume_btn then
    local send_btn = sf.screen.find({ contentDescription = 'Send', visible = true })
    if activate_item(send_btn) then
      sf.speak('Voice message sent', { interrupt = true })
    else
      sf.speak('Send button not found', { interrupt = true })
    end
    return
  end

  -- State 3: Idle chat screen (Record voice message button is visible)
  local record_btn = sf.screen.find({ contentDescription = 'Record voice message', visible = true })
  if not record_btn then
    sf.speak('Record button not found', { interrupt = true })
    return
  end

  if start_locked_recording(record_btn) then
    sf.vibrate(40)
  else
    sf.speak('Could not start recording', { interrupt = true })
  end
end)

sf.onCommand('pause_or_resume', function()
  local pause_btn = sf.screen.find({ text = 'Pause', visible = true })
  if pause_btn then
    if activate_item(pause_btn) then
      sf.speak('Recording paused', { interrupt = true })
    else
      sf.speak('Could not pause recording', { interrupt = true })
    end
    return
  end

  local resume_btn = sf.screen.find({ text = 'Resume', visible = true })
  if resume_btn then
    if activate_item(resume_btn) then
      sf.vibrate(40)
    else
      sf.speak('Could not resume recording', { interrupt = true })
    end
    return
  end

  sf.speak('No active recording', { interrupt = true })
end)

sf.onCommand('cancel_or_delete', function()
  local pause_btn = sf.screen.find({ text = 'Pause', visible = true })
  if pause_btn then
    local cancel_btn = sf.screen.find({ text = 'Cancel', visible = true })
    if activate_item(cancel_btn) then
      sf.speak('Recording cancelled', { interrupt = true })
    else
      sf.speak('Cancel button not found', { interrupt = true })
    end
    return
  end

  local resume_btn = sf.screen.find({ text = 'Resume', visible = true })
  if resume_btn then
    local delete_btn = sf.screen.find({ contentDescription = 'Delete', className = 'ImageView', visible = true })
    if activate_item(delete_btn) then
      sf.speak('Recording deleted', { interrupt = true })
    else
      sf.speak('Delete button not found', { interrupt = true })
    end
    return
  end

  sf.speak('No active recording', { interrupt = true })
end)

sf.onCommand('selection_reply', function()
  local reply_btn = sf.screen.find({
    className = 'FrameLayout',
    clickable = true,
    visible = true,
    has = { className = 'TextView', text = 'Reply' },
    hasDepth = 1,
  })
  if not reply_btn then
    reply_btn = sf.screen.find({ className = 'TextView', text = 'Reply', visible = true })
  end
  if activate_clickable_or_parent(reply_btn) then
    sf.speak('Reply', { interrupt = true })
  else
    sf.speak('Reply button not found', { interrupt = true })
  end
end)

sf.onCommand('selection_forward', function()
  local forward_btn = sf.screen.find({
    className = 'ImageButton',
    contentDescription = 'Forward',
    visible = true,
  })
  if not forward_btn then
    forward_btn = sf.screen.find({
      className = 'ImageButton',
      clickable = true,
      visible = true,
      has = { className = 'TextView', text = 'Forward' },
      hasDepth = 1,
    })
  end
  if activate_clickable_or_parent(forward_btn) then
    sf.speak('Forward', { interrupt = true })
  else
    sf.speak('Forward button not found', { interrupt = true })
  end
end)

sf.onCommand('selection_share', function()
  local share_btn = sf.screen.find({
    className = 'ImageButton',
    contentDescription = 'Share',
    visible = true,
  })
  if activate_item(share_btn) then
    sf.speak('Share', { interrupt = true })
  else
    sf.speak('Share button not found', { interrupt = true })
  end
end)

sf.onCommand('selection_delete', function()
  local delete_btn = sf.screen.find({
    className = 'ImageButton',
    contentDescription = 'Delete',
    visible = true,
  })
  if activate_item(delete_btn) then
    sf.speak('Delete', { interrupt = true })
  else
    sf.speak('Delete button not found', { interrupt = true })
  end
end)
