-- hana-style behaviour for Hyprland (the config.toml counterpart)
-- Loads themes/akai.lua for visuals and binds.lua for keys.

local theme = require("themes.akai")

---- MONITORS / ENVIRONMENT ----

-- 150% scaling
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1.6 })

local cursor_theme, cursor_size = "milk-cursor", "24"
local home = os.getenv("HOME")

hl.env("XCURSOR_THEME", cursor_theme)
hl.env("XCURSOR_SIZE", cursor_size)
-- full paths: "~" is not expanded here
hl.env("XCURSOR_PATH", home .. "/.local/share/icons:" .. home .. "/.icons:/usr/share/icons")

---- CORE OPTIONS ----

hl.config({
    general = {
        layout           = "master",
        resize_on_border = false,
        allow_tearing    = true,
        snap = { enabled = true, window_gap = 16, monitor_gap = 16 }, -- [drag] snap_distance
    },
    master = {
        orientation = "left",   -- side = "left"
        mfact       = 0.5,      -- width = 50%
        new_status  = "slave",  -- "lifo": new windows join the stack
        new_on_top  = false,    -- ...at its tail
    },
    scrolling = {
        column_width = 0.5,
        fullscreen_on_one_column = false,
    },
    input = {
        kb_layout     = "us",
        follow_mouse  = 1,
        sensitivity   = 0,
        accel_profile = "flat", -- no mouse acceleration
        touchpad      = { natural_scroll = false },
    },
    cursor = { no_warps = true, enable_hyprcursor = false }, -- use XCursor themes
})

---- STARTUP ----

hl.on("hyprland.start", function()
    hl.exec_cmd("hyprctl setcursor " .. cursor_theme .. " " .. cursor_size)
    hl.exec_cmd("gsettings set org.gnome.desktop.interface cursor-theme " .. cursor_theme) -- GTK apps
    hl.exec_cmd("gsettings set org.gnome.desktop.interface cursor-size " .. cursor_size)
    hl.exec_cmd("waybar")
end)

---- hana FEATURES ----

-- Global on purpose: binds.lua uses it
hana = {}

local COUNT = 8

local layouts = {
    { name = "master",        variants = { "lifo", "fifo" },    default = 1, icons = { "[]=", "[]=" } },
    { name = "monocle",       variants = { "gapless", "gaps" }, default = 2, icons = { "[M] <->", "[M] >-<" } },
    { name = "lua:hana_grid", variants = { "rigid", "relaxed" }, default = 2, icons = { "[+] [#]", "[+] [~]" } },
    { name = "lua:hana_fib",  variants = { "-" },               default = 1, icons = { "[@]" } },
    { name = "scrolling",     variants = { "-" },               default = 1, icons = { "[|]" } },
}

-- per-workspace layout and variant (global_layout = false)
local state = {}
for ws = 1, COUNT do
    state[ws] = { layout = 1, variant = {} }
    for i, l in ipairs(layouts) do state[ws].variant[i] = l.default end
end

local function current_ws()
    local ws = hl.get_active_workspace()
    if ws and state[ws.id] then return ws.id end
    return 1
end

local function current_layout()
    local s = state[current_ws()]
    return layouts[s.layout], s.variant[s.layout], s
end

local function apply(ws)
    local s = state[ws]
    local l = layouts[s.layout]
    local gapless = l.name == "monocle" and s.variant[s.layout] == 1
    hl.workspace_rule({
        workspace = tostring(ws),
        layout    = l.name,
        gaps_in   = gapless and 0 or theme.gaps_in,
        gaps_out  = gapless and 0 or theme.gaps_out,
    })
end

-- Tell the bar which layout is active
local function publish(signal)
    local l, v = current_layout()
    local f = io.open((os.getenv("XDG_RUNTIME_DIR") or "/tmp") .. "/hana-layout", "w")
    if f then
        f:write(l.icons[v] .. "\n")
        f:close()
    end
    if signal then hl.exec_cmd("pkill -RTMIN+8 waybar") end
end

local function apply_master_variant()
    local v = state[current_ws()].variant[1]
    hl.config({ master = { new_status = v == 2 and "master" or "slave" } })
end

for ws = 1, COUNT do apply(ws) end

function hana.cycle_layout(dir)
    local _, _, s = current_layout()
    s.layout = (s.layout - 1 + dir) % #layouts + 1
    apply(current_ws())
    publish(true)
end

function hana.cycle_variant(dir)
    local l, v, s = current_layout()
    s.variant[s.layout] = (v - 1 + dir) % #l.variants + 1
    apply(current_ws())
    apply_master_variant()
    if l.name == "lua:hana_grid" then hl.dispatch(hl.dsp.layout("refresh")) end
    publish(true)
end

---- Custom layouts: hana's grid and fibonacci ----

hl.layout.register("hana_grid", {
    recalculate = function(ctx)
        local n = #ctx.targets
        if n == 0 then return end
        local cols = n == 3 and 3 or math.ceil(math.sqrt(n))
        local rows = math.ceil(n / cols)
        local last = n % cols
        local win = ctx.targets[1].window
        local ws = win and win.workspace and win.workspace.id
        local relaxed = not state[ws] or state[ws].variant[3] == 2
        local a = ctx.area
        for i, target in ipairs(ctx.targets) do
            local col, row = (i - 1) % cols, math.floor((i - 1) / cols)
            local in_row = (relaxed and last ~= 0 and row == rows - 1) and last or cols
            local w, h = a.w / in_row, a.h / rows
            target:place({ x = a.x + col * w, y = a.y + row * h, w = w, h = h })
        end
    end,
    layout_msg = function() return true end,
})

hl.layout.register("hana_fib", {
    recalculate = function(ctx)
        local n = #ctx.targets
        local sides    = { "left", "top", "right", "bottom" }
        local opposite = { "right", "bottom", "left", "top" }
        local area = ctx.area
        for i, target in ipairs(ctx.targets) do
            if i == n then
                target:place(area)
            else
                local k = (i - 1) % 4 + 1
                target:place(ctx:split(area, sides[k], 0.5))
                area = ctx:split(area, opposite[k], 0.5)
            end
        end
    end,
})

---- Focus and window movement ----

function hana.focus_cycle(dir)
    local name = current_layout().name
    if name == "master" or name == "monocle" then
        hl.dispatch(hl.dsp.layout(dir > 0 and "cyclenext" or "cycleprev"))
    elseif name == "scrolling" then
        hl.dispatch(hl.dsp.layout(dir > 0 and "focus r" or "focus l"))
    else
        hl.dispatch(hl.dsp.window.cycle_next({ next = dir > 0 }))
    end
end

function hana.move_window(dir)
    local name = current_layout().name
    if name == "master" then
        hl.dispatch(hl.dsp.layout(dir > 0 and "swapnext" or "swapprev"))
    elseif name == "scrolling" then
        hl.dispatch(hl.dsp.layout(dir > 0 and "swapcol r" or "swapcol l"))
    elseif dir > 0 then
        hl.dispatch(hl.dsp.window.swap({ next = true }))
    else
        hl.dispatch(hl.dsp.window.swap({ prev = true }))
    end
end

local function tiled_here()
    local list, ws = {}, current_ws()
    for _, w in ipairs(hl.get_windows()) do
        if w.workspace and w.workspace.id == ws and not w.floating then
            list[#list + 1] = w
        end
    end
    return list
end

-- Swap the focused window with the previously focused one.
-- follow = true: focus moves to the previous window (hana's swap_master_focus_swap)
function hana.swap_previous(follow)
    local cur = hl.get_active_window()
    if not cur or cur.floating then return end
    local prev
    for _, w in ipairs(tiled_here()) do
        if w.stable_id ~= cur.stable_id
            and (not prev or w.focus_history_id < prev.focus_history_id) then
            prev = w
        end
    end
    if not prev then return end
    hl.dispatch(hl.dsp.window.swap({ target = prev, window = cur }))
    hl.dispatch(hl.dsp.focus({ window = follow and prev or cur }))
end

-- stack_top / stack_bottom: grow the first or last window of the stack
function hana.grow_stack(which)
    if current_layout().name ~= "master" then return end
    local list = tiled_here()
    local master_x = math.huge
    for _, w in ipairs(list) do master_x = math.min(master_x, w.at.x) end
    local pick
    for _, w in ipairs(list) do
        if w.at.x > master_x and (not pick
            or (which == "top" and w.at.y < pick.at.y)
            or (which == "bottom" and w.at.y > pick.at.y)) then
            pick = w
        end
    end
    if pick then
        hl.dispatch(hl.dsp.window.resize({ x = 0, y = 60, relative = true, window = pick }))
    end
end

---- Minimize (LIFO / FIFO / all) ----

local minimized = {} -- stable_ids, oldest first

local function find(id)
    for _, w in ipairs(hl.get_windows()) do
        if w.stable_id == id then return w end
    end
end

local function send(w, ws)
    hl.dispatch(hl.dsp.window.move({ workspace = ws, window = w, follow = false }))
end

function hana.minimize()
    local w = hl.get_active_window()
    if not w then return end
    minimized[#minimized + 1] = w.stable_id
    send(w, "special:minimized")
end

function hana.unminimize(order)
    while #minimized > 0 do
        local w = find(table.remove(minimized, order == "fifo" and 1 or #minimized))
        if w then
            send(w, current_ws())
            hl.dispatch(hl.dsp.focus({ window = w }))
            return
        end
    end
end

function hana.unminimize_all()
    for _, id in ipairs(minimized) do
        local w = find(id)
        if w then send(w, current_ws()) end
    end
    minimized = {}
end

---- Workspaces, tags, pinning, all-view ----

-- Hyprland windows live on one workspace. To mimic tags, a tagged window
-- follows you to whichever of its workspaces you're viewing.
local tags = {}      -- stable_id -> { [ws] = true }
local all_view = nil -- { ws = n, home = { [stable_id] = ws } }

local function leave_all_view()
    if not all_view then return end
    local saved = all_view
    all_view = nil
    for id, home in pairs(saved.home) do
        local w = find(id)
        if w then send(w, home) end
    end
end

function hana.toggle_all_view()
    if all_view then return leave_all_view() end
    all_view = { ws = current_ws(), home = {} }
    for _, w in ipairs(hl.get_windows()) do
        local id = w.workspace and w.workspace.id
        if id and state[id] and id ~= all_view.ws then
            all_view.home[w.stable_id] = id
            send(w, all_view.ws)
        end
    end
end

function hana.goto_ws(ws)
    leave_all_view()
    hl.dispatch(hl.dsp.focus({ workspace = ws }))
end

function hana.move_to_ws(ws)
    local w = hl.get_active_window()
    if not w then return end
    local t = tags[w.stable_id]
    if t then
        local n = 0
        for _ in pairs(t) do n = n + 1 end
        if n == COUNT then return end -- pinned windows stay put
    end
    tags[w.stable_id] = nil
    if all_view then all_view.home[w.stable_id] = nil end
    send(w, ws)
end

function hana.toggle_tag(ws)
    local w = hl.get_active_window()
    if not w then return end
    local cur = current_ws()
    local t = tags[w.stable_id] or { [w.workspace.id] = true }
    if t[ws] then
        t[ws] = nil
        local other
        for i = 1, COUNT do
            if t[i] then other = i break end
        end
        if not other then t[ws] = true
        elseif ws == cur then send(w, other) end
    else
        t[ws], t[cur] = true, true
    end
    tags[w.stable_id] = t
end

function hana.toggle_pin()
    local w = hl.get_active_window()
    if not w then return end
    local t, n = tags[w.stable_id] or {}, 0
    for _ in pairs(t) do n = n + 1 end
    if n == COUNT then
        tags[w.stable_id] = nil
    else
        t = {}
        for i = 1, COUNT do t[i] = true end
        tags[w.stable_id] = t
    end
end

hl.on("workspace.active", function(ws)
    if not ws or not state[ws.id] then return end
    if all_view and all_view.ws ~= ws.id then leave_all_view() end
    for _, w in ipairs(hl.get_windows()) do
        local t = tags[w.stable_id]
        if t and t[ws.id] and w.workspace and w.workspace.id > 0 and w.workspace.id ~= ws.id then
            send(w, ws.id)
        end
    end
    apply_master_variant()
    publish(true)
end)

hl.on("window.close", function(w)
    if w then tags[w.stable_id] = nil end
end)

publish(false)

---- WINDOW RULES ([workspace.rules]) ----

hl.window_rule({ name = "float-spectacle", match = { class = "^[Ss]pectacle$" }, float = true })

local rules = {
    [1] = { "firefox", "Navigator" },
    [2] = { "discord", "vesktop", "equibop" },
    [3] = { "com\\.github\\.th_ch\\.youtube_music" },
    [4] = { "OpenTabletDriver\\.UX" },
    [5] = { "steam", "steam\\.exe", "wine", "proton", "noita", "noita\\.exe", "osu!", "DDNet",
            "isaac-ng\\.exe", "java", "Minecraft", "Etterna", "ULTRAKILL", "ULTRAKILL\\.exe" },
    [6] = { "emacs" },
    [7] = { "prismlauncher", "freetube", "gimp" },
    [8] = { "deluge", "stremio", "stremio-enhanced", "mpv" },
}

for ws, classes in pairs(rules) do
    hl.window_rule({
        name      = "workspace-" .. ws,
        match     = { class = "^(" .. table.concat(classes, "|") .. ")$" },
        workspace = ws .. " silent",
    })
end

hl.window_rule({
    name = "suppress-maximize-events",
    match = { class = ".*" },
    suppress_event = "maximize",
})

hl.window_rule({
    name = "fix-xwayland-drags",
    match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
    no_focus = true,
})

require("binds")
