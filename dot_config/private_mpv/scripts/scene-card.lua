-- Save a scene for a Mandarin flashcard: the current picture plus the subtitle lines you choose.
--
-- Ctrl+z: takes the picture, pauses, then asks for the first line, the last line, and lets you edit the
-- joined text. Enter saves to the vault's Flashcards/Scenes.md (picture in Flashcards/Scenes/), Esc cancels.
-- Nothing is written to the vault until the final Enter. Ask Claude to "sort my pile" to make the cards.
--
-- Options (script-opts/scene-card.conf or --script-opts=scene-card-dir=...):

local mp = require "mp"
local utils = require "mp.utils"
local input = require "mp.input"
local options = require "mp.options"

local o = {
    dir = "~/Documents/Obsidian/Mandarin/Flashcards",
    width = 1280,    -- saved picture width
    window = 90,     -- seconds of subtitles listed either side of the picture
    max_lines = 15,  -- most lines offered for one card
}
options.read_options(o, "scene-card")

local HEADER = [[# Scenes

Pictures and subtitle lines saved with Ctrl+Z in mpv. Not cards yet: ask Claude to sort the pile.

]]
local ENDINGS = { "，", "。", "？", "！", "…", "、", "；", "：", "—", "”", "」", ",", ".", "?", "!", ";", ":" }
local busy = false

local function say(text, secs) mp.osd_message(text, secs or 3) end

local function run(args)
    local r = mp.command_native({ name = "subprocess", args = args, playback_only = false,
                                  capture_stdout = true, capture_stderr = true })
    if r and r.status == 0 then return r.stdout end
end

local function clock(t)
    t = math.max(0, math.floor(t))
    return string.format("%02d:%02d:%02d", math.floor(t / 3600), math.floor(t / 60) % 60, t % 60)
end

-- Chinese characters U+4E00–U+9FFF are the bytes E4 B8 80 – E9 BF BF.
local function has_chinese(s) return s:find("[\228-\233][\128-\191][\128-\191]") ~= nil end

local function clean(s)
    s = s:gsub("{\\[^}]*}", ""):gsub("<[^>]+>", ""):gsub("\\[Nn]", " "):gsub("　", " ")
    return (s:gsub("%s+", " "):gsub("^ ", ""):gsub(" $", ""))
end

local function parse_srt(text, offset)
    local cues, cur = {}, nil
    text = text:gsub("^\239\187\191", ""):gsub("\r\n?", "\n")
    local function finish()
        if cur then
            cur.text = clean(table.concat(cur.lines, " "))
            if cur.text ~= "" then cues[#cues + 1] = cur end
        end
        cur = nil
    end
    for line in (text .. "\n"):gmatch("(.-)\n") do
        local h1, m1, s1, f1, h2, m2, s2, f2 =
            line:match("(%d+):(%d+):(%d+)[,.](%d+)%s*%-%->%s*(%d+):(%d+):(%d+)[,.](%d+)")
        if h1 then
            finish()
            cur = { lines = {}, from = h1 * 3600 + m1 * 60 + s1 + f1 / 1000 + offset,
                    to = h2 * 3600 + m2 * 60 + s2 + f2 / 1000 + offset }
        elseif line:match("^%s*$") then
            finish()
        elseif cur then
            cur.lines[#cur.lines + 1] = line
        end
    end
    finish()
    table.sort(cues, function(a, b) return a.from < b.from end)
    return cues
end

local function load_track(track, now)
    if track.external then
        local path = track["external-filename"]
        if not path then return {} end
        if path:lower():match("%.srt$") then
            local f = io.open(path, "rb")
            if not f then return {} end
            local text = f:read("*a")
            f:close()
            if not run({ "iconv", "-f", "UTF-8", "-t", "UTF-8", path }) then
                text = run({ "iconv", "-f", "GB18030", "-t", "UTF-8", path }) or text
            end
            return parse_srt(text, 0)
        end
        return parse_srt(run({ "ffmpeg", "-v", "error", "-i", path, "-f", "srt", "-" }) or "", 0)
    end
    -- Inside the video: read only the part around the picture, as films can be tens of GB.
    local from = math.max(0, now - o.window)
    return parse_srt(run({ "ffmpeg", "-v", "error", "-ss", tostring(from), "-t", tostring(o.window * 2),
                           "-i", mp.get_property("path"), "-map", "0:" .. tostring(track["ff-index"]),
                           "-f", "srt", "-" }) or "", from)
end

-- The subtitles on screen if they are Chinese, otherwise another Chinese track (simplified first).
local function find_cues(now)
    local tracks = {}
    for _, t in ipairs(mp.get_property_native("track-list") or {}) do
        if t.type == "sub" then
            local lang = (t.lang or ""):lower()
            t.rank = t.selected and 0 or lang:find("hans") and 1 or
                     (lang:find("^zh") or lang == "chi" or lang == "cmn") and 2 or t.external and 3 or nil
            if t.rank then tracks[#tracks + 1] = t end
        end
    end
    table.sort(tracks, function(a, b) return a.rank == b.rank and a.id < b.id or a.rank < b.rank end)
    for _, t in ipairs(tracks) do
        local near, chinese = {}, false
        for _, c in ipairs(load_track(t, now)) do
            if c.to >= now - o.window and c.from <= now + o.window then
                near[#near + 1] = c
                chinese = chinese or has_chinese(c.text)
            end
        end
        if chinese then return near end
    end
    return {}
end

local function join(cues, first, last)
    local out = ""
    for i = first, last do
        local text, ended = cues[i].text, false
        for _, e in ipairs(ENDINGS) do ended = ended or text:sub(-#e) == e end
        out = out .. text .. (ended and "" or i == last and "。" or "，")
    end
    return out
end

local function title()
    local t = mp.get_property("filename/no-ext") or "video"
    t = t:gsub("%s+[%w%-]+%-%d%d%d%d?p.*$", "")
    return (t:gsub("·", "-"))
end

-- HDR films: a screenshot from a window in HDR mode comes out about half as bright as it should. So a second, hidden
-- mpv with default settings reads the same frame from the file while the menus are open. If that fails, the
-- screenshot is used.
local function grab_hdr(s, now)
    local gamma = mp.get_property("video-params/gamma")
    if gamma ~= "pq" and gamma ~= "hlg" then return end
    s.grab_dir = s.shot:gsub("%.jpg$", "-hdr")
    s.grabbing = true
    local vf = "scale=" .. o.width .. ":-2,format=yuv420p"
    local w, h, x, y = (mp.get_property("video-crop") or ""):match("^(%d+)x(%d+)%+(%d+)%+(%d+)$")
    if w and tonumber(w) > 0 then vf = string.format("lavfi=[crop=%s:%s:%s:%s],", w, h, x, y) .. vf end
    mp.command_native_async({ name = "subprocess", playback_only = false, capture_stdout = true, capture_stderr = true,
        args = { "timeout", "30", "mpv", "--no-config", "--really-quiet", "--no-audio", "--no-sub", "--vo=image",
                 "--vo-image-format=jpg", "--vo-image-jpeg-quality=95", "--vo-image-outdir=" .. s.grab_dir,
                 string.format("--start=%.3f", math.max(0, now - 0.01)), "--frames=1", "--vf=" .. vf,
                 "--", mp.get_property("path") } },
        function()
            s.grabbing = false
            if s.cleanup then return s.cleanup() end
            if s.when_ready then s.when_ready() end
        end)
end

local function save(s, text)
    text = clean(text)
    if text == "" then return false, "no text" end
    local dir = mp.command_native({ "expand-path", o.dir })
    local name = os.date("scene-%Y%m%d-%H%M%S.jpg")
    run({ "mkdir", "-p", dir .. "/Scenes" })
    local grabbed = s.grab_dir and s.grab_dir .. "/00000001.jpg"
    local shot = grabbed and utils.file_info(grabbed) and grabbed or s.shot
    if not run({ "ffmpeg", "-v", "error", "-n", "-i", shot, "-vf",
                 "scale='min(" .. o.width .. ",iw)':-2", "-q:v", "3", dir .. "/Scenes/" .. name }) then
        return false, "could not write the picture"
    end
    local note = dir .. "/Scenes.md"
    local is_new = utils.file_info(note) == nil
    local f, err = io.open(note, "a")
    if not f then return false, err end
    if is_new then f:write(HEADER) end
    f:write(string.format("- %s · %s · %s · %s\n  ![[%s|480]]\n", text, os.date("%Y-%m-%d"), title(), s.span, name))
    f:close()
    return true
end

local function capture()
    if busy then return end
    local now = mp.get_property_number("time-pos")
    if not now or not mp.get_property("video-params/w") then return say("No video to capture") end
    busy = true
    local was_paused = mp.get_property_native("pause")
    mp.set_property_native("pause", true)

    local s = { shot = os.tmpname() .. ".jpg", span = clock(now) }
    os.remove((s.shot:gsub("%.jpg$", "")))
    local function finish(message)
        local function cleanup()
            os.remove(s.shot)
            if s.grab_dir then
                os.remove(s.grab_dir .. "/00000001.jpg")
                os.remove(s.grab_dir)
            end
        end
        if s.grabbing then s.cleanup = cleanup else cleanup() end
        busy = false
        mp.set_property_native("pause", was_paused)
        say(message)
    end
    -- "video" leaves the subtitles off the picture, so it can go on the front of a card.
    if not mp.commandv("screenshot-to-file", s.shot, "video") or not utils.file_info(s.shot) then
        return finish("Could not take the picture")
    end

    grab_hdr(s, now)

    -- Runs one menu; closing it without choosing cancels the whole capture.
    local function ask(kind, req, on_submit)
        local chosen = false
        req.keep_open = false
        req.submit = function(value)
            chosen = true
            mp.add_timeout(0.05, function() on_submit(value) end)
        end
        req.closed = function()
            if not chosen then finish("Cancelled, nothing saved") end
        end
        input[kind](req)
    end

    local function edit(text)
        ask("get", { prompt = "Card text (Enter saves, Esc cancels):", default_text = text, id = "scene-card" },
            function(value)
                local function write()
                    local ok, err = save(s, value)
                    finish(ok and "Saved to Scenes\n" .. clean(value) or "Not saved: " .. tostring(err))
                end
                if not s.grabbing then return write() end
                say("Saving…", 30)
                s.when_ready = write
            end)
    end

    say("Reading subtitles…", 10)
    local delay = mp.get_property_number("sub-delay", 0)
    local cues = find_cues(now - delay)
    say("", 0)
    if #cues == 0 then return edit("") end

    local current, items = 1, {}
    for i, c in ipairs(cues) do
        if c.from + delay <= now + 0.3 then current = i end
        items[i] = clock(c.from + delay) .. "  " .. c.text
    end
    ask("select", { prompt = "First line:", items = items, default_item = current }, function(first)
        local rest = {}
        for i = first, math.min(#cues, first + o.max_lines - 1) do rest[#rest + 1] = items[i] end
        ask("select", { prompt = "Last line:", items = rest, default_item = 1 }, function(n)
            local last = first + n - 1
            s.span = clock(cues[first].from + delay) .. "–" .. clock(cues[last].to + delay)
            edit(join(cues, first, last))
        end)
    end)
end

mp.add_key_binding("Ctrl+z", "capture", capture)
