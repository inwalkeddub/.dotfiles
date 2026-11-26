
-- Caps Lock -> F18 (hidutil mapping resets at reboot; re-applied here since
-- Hammerspoon launches at login)
hs.execute([[/usr/bin/hidutil property --set '{"UserKeyMapping":[{"HIDKeyboardModifierMappingSrc":0x700000039,"HIDKeyboardModifierMappingDst":0x70000006D}]}']])

-- Hyper activity log: every F18 press/release and hyper key, timestamped, so
-- phantom input (e.g. a glitching keyboard) can be traced afterwards.
-- Lives in XDG state; `tail -f ~/.local/state/hammerspoon/hyper.log` to watch.
local logDir = (os.getenv("XDG_STATE_HOME") or (os.getenv("HOME") .. "/.local/state")) .. "/hammerspoon"
hs.fs.mkdir(logDir)
local logPath = logDir .. "/hyper.log"
local function hyperLog(msg)
    local f = io.open(logPath, "a")
    if f then
        f:write(os.date("%Y-%m-%d %H:%M:%S ") .. msg .. "\n")
        f:close()
    end
end

-- F18 held = hyper layer. The modal exits on F18 release; if that release is
-- ever lost, a 3s safety timer exits it so a later stray key can't fire.
local hyper = hs.hotkey.modal.new()
local hyperTimeout = nil
hs.hotkey.bind({}, "f18",
    function()
        hyperLog("F18 down")
        hyper:enter()
        if hyperTimeout then hyperTimeout:stop() end
        hyperTimeout = hs.timer.doAfter(3, function()
            hyperLog("F18 held >3s: exiting hyper (lost key-up?)")
            hyper:exit()
        end)
    end,
    function()
        hyperLog("F18 up")
        if hyperTimeout then hyperTimeout:stop(); hyperTimeout = nil end
        hyper:exit()
    end)

-- Bind a hyper key, logging each time it fires.
local function hyperBind(key, desc, fn)
    hyper:bind({}, key, function()
        hyperLog("hyper-" .. key .. " " .. desc .. " (front: " .. (hs.application.frontmostApplication():name() or "?") .. ")")
        fn()
    end)
end

-- Caps+letter app switching
local apps = {
    t = "iTerm",
    s = "Safari",
    c = "Claude",
    g = "Things3",
    p = "Preview",
    m = "Messages",
    l = "Mail",
    u = "Music",
    n = "Notes",
    r = "Google Chrome",
    d = "Finder",
    k = "Anki",
    a = "Emacs", -- the always-open GUI Emacs (also hosts the server emacsclient uses)
}
for key, app in pairs(apps) do
    hyperBind(key, "-> " .. app, function() hs.application.launchOrFocus(app) end)
end

-- Edit any text field in emacsclient, then paste the result back.
-- Bind: hyper-E. Finish editing in Emacs with C-x # (server-edit).
-- Requires the Emacs server: (server-start) in init.el, or `emacs --daemon`.

local emacsclient = "/opt/homebrew/bin/emacsclient" -- `which emacsclient` to check;
                                                    -- /usr/local/bin on Intel Macs
local tmpfile = os.getenv("HOME") .. "/.hs-edit-buffer.md" -- .md gets you markdown-mode

hyperBind("e", "edit field in emacsclient", function()
  local app = hs.application.frontmostApplication()
  local oldClipboard = hs.pasteboard.getContents()

  -- Grab whatever is in the focused field
  hs.eventtap.keyStroke({"cmd"}, "a")
  hs.eventtap.keyStroke({"cmd"}, "c")

  hs.timer.doAfter(0.2, function()
    local text = hs.pasteboard.getContents() or ""
    local f = io.open(tmpfile, "w")
    f:write(text)
    f:close()

    -- Without -n, emacsclient blocks until you hit C-x # in Emacs
    local task = hs.task.new(emacsclient, function(exitCode)
      if exitCode ~= 0 then
        hs.alert.show("emacsclient failed — is the Emacs server running?")
        return
      end
      local f2 = io.open(tmpfile, "r")
      local edited = f2:read("*a")
      f2:close()

      hs.pasteboard.setContents(edited)
      app:activate()
      hs.timer.doAfter(0.25, function()
        hs.eventtap.keyStroke({"cmd"}, "a")
        hs.eventtap.keyStroke({"cmd"}, "v")
        -- restore your real clipboard after the paste lands
        if oldClipboard then
          hs.timer.doAfter(0.5, function()
            hs.pasteboard.setContents(oldClipboard)
          end)
        end
      end)
    end, {"-c", tmpfile}) -- -c opens a new GUI frame; drop it to reuse an existing one
    task:start()
  end)
end)

-- Clip to org-capture from any app: hyper-O.
-- Copies the selection, asks the front app for URL/title (Safari, Chrome,
-- NetNewsWire, Preview; other apps fall back to the window title), and opens
-- Doom's small capture frame with the "w" template (see +my/org-clip in
-- ~/.doom.d/config.el). C-c C-c files it under notes.org → Inbox; C-c C-k aborts.
local sources = {
  ["Safari"]        = 'tell application "Safari" to return {URL of front document, name of front document}',
  ["Google Chrome"] = 'tell application "Google Chrome" to return {URL of active tab of front window, title of active tab of front window}',
  ["NetNewsWire"]   = 'tell application "NetNewsWire" to return {url of current article, title of current article}',
  ["Preview"]       = 'tell application "Preview" to return {"file:" & path of front document, name of front document}',
}

local function elispString(s)
  return '"' .. s:gsub('\\', '\\\\'):gsub('"', '\\"') .. '"'
end

hyperBind("o", "org-capture clip", function()
  local app = hs.application.frontmostApplication()
  local oldClipboard = hs.pasteboard.getContents()
  local before = hs.pasteboard.changeCount()
  hs.eventtap.keyStroke({"cmd"}, "c")

  hs.timer.doAfter(0.2, function()
    -- Only use the clipboard if ⌘C actually copied something new
    local body = ""
    if hs.pasteboard.changeCount() ~= before then
      body = hs.pasteboard.getContents() or ""
      if oldClipboard then hs.pasteboard.setContents(oldClipboard) end
    end

    local link, title = "", nil
    local script = sources[app:name()]
    if script then
      local ok, result = hs.osascript.applescript(script)
      if ok and type(result) == "table" then
        link, title = result[1] or "", result[2]
      end
    end
    if not title or title == "" then
      local win = app:focusedWindow()
      title = (win and win:title() ~= "" and win:title()) or app:name()
    end

    local form = string.format("(+my/org-clip %s %s %s)",
      elispString(link), elispString(title), elispString(body))
    hs.task.new(emacsclient, function(exitCode)
      if exitCode ~= 0 then
        hs.alert.show("org clip failed — is Emacs running?")
        return
      end
      hs.application.launchOrFocus("Emacs")
    end, {"-e", form}):start()
  end)
end)

-- French verb lookup: hyper-F. Copies the selected word (Books adds quotes and
-- an "Excerpt From …" footer — stripped), then opens a small Emacs frame where
-- Claude (via gptel) shows the form, infinitive and conjugation tables
-- (see +my/french-verb in ~/.doom.d/config.el). q closes the frame.
hyperBind("f", "French verb lookup", function()
  local oldClipboard = hs.pasteboard.getContents()
  local before = hs.pasteboard.changeCount()
  hs.eventtap.keyStroke({"cmd"}, "c")

  hs.timer.doAfter(0.2, function()
    if hs.pasteboard.changeCount() == before then
      hs.alert.show("Select a word first")
      return
    end
    local text = hs.pasteboard.getContents() or ""
    if oldClipboard then hs.pasteboard.setContents(oldClipboard) end

    text = text:gsub("\n%s*\nExcerpt From.*$", "")   -- Books citation footer
    -- quotes Books wraps around it; one gsub each, since a [“”«»] class would
    -- match single UTF-8 bytes and mangle accented letters (û, À, …)
    for _, q in ipairs({"“", "”", "«", "»", '"'}) do
      text = text:gsub(q, "")
    end
    text = text:gsub("^%s+", ""):gsub("[%s%p]+$", "") -- trim spaces and trailing punctuation
    if text == "" then return end

    hs.task.new(emacsclient, function(exitCode)
      if exitCode ~= 0 then
        hs.alert.show("French lookup failed — is Emacs running?")
        return
      end
      hs.application.launchOrFocus("Emacs")
    end, {"-e", string.format("(+my/french-verb %s)", elispString(text))}):start()
  end)
end)
