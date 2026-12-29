-- akai: hana's default theme, ported to Hyprland (visuals only)

-- hana sizes things as percentages of the screen. Set your monitor's height here.
local screen_h = 1080

local function round(n) return math.floor(n + 0.5) end

local T = {
    primary     = "#ac3232",
    secondary   = "#52263e",
    alternative = "#007373",
    bg          = "#0d0d14",

    -- hana halves percentages for borders and gaps: 1% and 2% -> 5px and 11px at 1080p
    border = round(screen_h * 0.01 * 0.5),
    gap    = round(screen_h * 0.02 * 0.5),
}

-- Hyprland applies gaps_in to BOTH neighbours, so halve it
T.gaps_in  = math.floor(T.gap / 2)
T.gaps_out = T.gap

hl.config({
    general = {
        gaps_in     = T.gaps_in,
        gaps_out    = T.gaps_out,
        border_size = T.border,
        col = {
            active_border   = "rgb(ac3232)",
            inactive_border = "rgb(52263e)",
        },
    },
    decoration = {
        rounding         = 0,
        active_opacity   = 1.0,
        inactive_opacity = 1.0,
        shadow = { enabled = false },
        -- used behind the transparent bar (picom's gaussian blur in your setup)
        blur = { enabled = true, size = 6, passes = 2 },
    },
    animations = { enabled = false },
    misc = {
        force_default_wallpaper = 0,
        disable_hyprland_logo   = true,
        disable_splash_rendering = true,
        background_color        = "rgb(0d0d14)",
    },
})

hl.layer_rule({ match = { namespace = "waybar" }, blur = true })

return T
