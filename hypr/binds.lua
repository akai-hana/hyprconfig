-- All keybindings (the binds.toml counterpart).
-- No "repeating" flags on WM binds, matching key_repeat = false.

local mod  = "SUPER"
local kill = "pkill -9"

local d = hl.dsp

local function key(keys, action, flags)
    hl.bind(mod .. " + " .. keys, action, flags)
end
local function run(keys, cmd) key(keys, d.exec_cmd(cmd)) end
local function fn(keys, f, arg)
    key(keys, function() f(arg) end)
end
local function msg(keys, m) key(keys, d.layout(m)) end

---- Window management ----
key("F",         d.window.fullscreen({ mode = "fullscreen" }))
key("SHIFT + F", d.window.close())

fn("T",               hana.minimize)
fn("SHIFT + T",       hana.unminimize, "lifo")
fn("ALT + T",         hana.unminimize, "fifo")
fn("SHIFT + ALT + T", hana.unminimize_all)

---- Tiling ----
fn("space",               hana.cycle_layout, 1)
fn("SHIFT + space",       hana.cycle_layout, -1)
fn("ALT + space",         hana.cycle_variant, 1)
fn("ALT + SHIFT + space", hana.cycle_variant, -1)
fn("Tab",                 hana.swap_previous, true)
fn("SHIFT + Tab",         hana.swap_previous, false)
run("grave", "hyprlauncher")
key("mouse:274", d.window.float({ action = "toggle" })) -- middle click
msg("mouse_up",   "move +col")  -- scroll up: view right (scrolling layout)
msg("mouse_down", "move -col")  -- scroll down: view left

key("mouse:272", d.window.drag(),   { mouse = true })
key("mouse:273", d.window.resize(), { mouse = true })

---- Master-stack ----
msg("H",         "mfact -0.025")
msg("L",         "mfact +0.025")
msg("SHIFT + H", "addmaster")
msg("SHIFT + L", "removemaster")
fn("N", hana.grow_stack, "top")
fn("O", hana.grow_stack, "bottom")

---- Focus cycling ----
fn("J",         hana.focus_cycle, -1)
fn("K",         hana.focus_cycle, 1)
fn("SHIFT + J", hana.move_window, -1)
fn("SHIFT + K", hana.move_window, 1)

---- Workspaces: 1-4, Q, W, E, R ----
for ws, k in ipairs({ "1", "2", "3", "4", "Q", "W", "E", "R" }) do
    fn(k,              hana.goto_ws, ws)
    fn("SHIFT + " .. k, hana.move_to_ws, ws)
    fn("ALT + " .. k,   hana.toggle_tag, ws)
end
fn("5",         hana.toggle_all_view)
fn("SHIFT + 5", hana.toggle_pin)

---- Bar ----
run("B", "pkill -SIGUSR1 waybar")
run("SHIFT + B", [[f="$HOME/.config/waybar/config.jsonc"; ]] ..
    [[if grep -q '"position": "bottom"' "$f"; then a=bottom b=top; else a=top b=bottom; fi; ]] ..
    [[sed -i "s/\"position\": \"$a\"/\"position\": \"$b\"/" "$f"; pkill -SIGUSR2 waybar]])

---- Reload / exit ----
key("SHIFT + Escape", d.reload_config())
key("SHIFT + Return", d.exit())

---- Programs ----
run("A",         "MOZ_USE_XINPUT2=1 firefox")
run("SHIFT + A", "~/.local/bin/firefox-sync.sh xpmraevm.default-default; " .. kill .. " firefox")
run("S",         "equibop")
run("SHIFT + S", kill .. " electron")
run("D",         "ghostty")
run("SHIFT + D", kill .. " ghostty")
run("I",         "xeyes")

run("Z",         "prismlauncher")
run("SHIFT + Z", "otd-daemon & gamemoderun osu!")
run("X",         "gamemoderun distrobox enter debian-box -- SDL_VIDEODRIVER=wayland ~/Games/t-client/DDNet")
run("SHIFT + X", "gamemoderun etterna")
run("C",         "steam steam://rungameid/1229490")
run("SHIFT + C", "steam")

run("V",         "pear-desktop")
run("SHIFT + V", "stremio-enhanced")

run("Y",         "thunar")
run("ALT + Y",   kill .. " thunar")

-- NOTE: chrysanth/picom are X11-side; see notes before relying on these
run("G",         "doas chrysanth")
run("SHIFT + G", "doas pkill -9 chrysanth; doas pkill -9 picom")

---- Hardware keys (not in hana; kept from your old Hyprland config) ----
local function media(k, cmd) hl.bind(k, d.exec_cmd(cmd), { locked = true }) end
media("XF86AudioRaiseVolume",  "wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+")
media("XF86AudioLowerVolume",  "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-")
media("XF86AudioMute",         "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle")
media("XF86AudioMicMute",      "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle")
media("XF86MonBrightnessUp",   "brightnessctl -e4 -n2 set 5%+")
media("XF86MonBrightnessDown", "brightnessctl -e4 -n2 set 5%-")
media("XF86AudioNext",         "playerctl next")
media("XF86AudioPause",        "playerctl play-pause")
media("XF86AudioPlay",         "playerctl play-pause")
media("XF86AudioPrev",         "playerctl previous")
