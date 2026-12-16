hl.monitor({
    output   = "",
    mode     = "1920x1080@180",
    position = "0x0",
    scale    = "1",
})

hl.on("hyprland.start", function()
    hl.exec_cmd("systemctl --user restart xdg-desktop-portal-hyprland xdg-desktop-portal")
    hl.exec_cmd("uwsm-app -- gnome-keyring-daemon --start --components=secrets,ssh,pkcs11")
    hl.exec_cmd("uwsm-app -- fcitx5 -rd")
    hl.exec_cmd("uwsm-app -- qs")
    hl.exec_cmd("uwsm-app -- hyprlauncher -d")
    hl.exec_cmd("uwsm-app -- mako")
    hl.exec_cmd("uwsm-app -- wl-paste --watch cliphist store")
    hl.exec_cmd("uwsm-app -- nm-applet")
    hl.exec_cmd("uwsm-app -- ~/.config/hypr/scripts/private-audio.py")
end)

hl.config({
    general = {
        gaps_in          = 5,
        gaps_out         = 10,
        border_size      = 2,
        resize_on_border = false,
        allow_tearing    = true,
        layout           = "dwindle",

        col = {
            active_border   = { colors = { "rgba(ffffffee)" }},
            inactive_border = "rgba(5e5e5eee)",
        },
    },

    decoration = {
        rounding         = 10,
        rounding_power   = 2,
        active_opacity   = 1.0,
        inactive_opacity = 1.0,

        shadow = {
            enabled      = true,
            range        = 4,
            render_power = 3,
            color        = 0xee1a1a1a,
        },

        blur = {
            enabled  = true,
            size     = 3,
            passes   = 1,
            vibrancy = 0.1696,
        },
    },

    animations = {
        enabled = true,
    },

    dwindle = {
        preserve_split = true,
    },

    master = {
        new_status = "master",
    },

    scrolling = {
        fullscreen_on_one_column = true,
    },

    render = {
        direct_scanout    = 2,
        send_content_type = false,
        cm_auto_hdr       = 0,
    },

    cursor = {
        no_hardware_cursors = 0,
    },

    misc = {
        force_default_wallpaper = 0,
        disable_hyprland_logo   = true,
    },

    layers = {
        allow_new_top_layers_over_existing_fullscreen = true,
    },

    input = {
        kb_layout     = "gb",
        follow_mouse  = 2,
        sensitivity   = 0,
        accel_profile = "flat",
    },
})

hl.curve("easeOutQuint",   { type = "bezier", points = { {0.23, 1},    {0.32, 1} } })
hl.curve("easeInOutCubic", { type = "bezier", points = { {0.65, 0.05}, {0.36, 1} } })
hl.curve("linear",         { type = "bezier", points = { {0, 0},       {1, 1}    } })
hl.curve("almostLinear",   { type = "bezier", points = { {0.5, 0.5},   {0.75, 1} } })
hl.curve("quick",          { type = "bezier", points = { {0.15, 0},    {0.1, 1}  } })
hl.curve("easy",           { type = "spring", mass = 1, stiffness = 238.1191, damping = 24.21279333 })

hl.animation({ leaf = "global",        enabled = true, speed = 10,   bezier = "default" })
hl.animation({ leaf = "border",        enabled = true, speed = 5.39, bezier = "easeOutQuint" })
hl.animation({ leaf = "windows",       enabled = true, speed = 4.79, spring = "easy" })
hl.animation({ leaf = "windowsIn",     enabled = true, speed = 4.1,  spring = "easy",         style = "popin 87%" })
hl.animation({ leaf = "windowsOut",    enabled = true, speed = 1.49, bezier = "linear",       style = "popin 87%" })
hl.animation({ leaf = "fadeIn",        enabled = true, speed = 1.73, bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut",       enabled = true, speed = 1.46, bezier = "almostLinear" })
hl.animation({ leaf = "fade",          enabled = true, speed = 3.03, bezier = "quick" })
hl.animation({ leaf = "layers",        enabled = true, speed = 3.81, bezier = "easeOutQuint" })
hl.animation({ leaf = "layersIn",      enabled = true, speed = 4,    bezier = "easeOutQuint", style = "fade" })
hl.animation({ leaf = "layersOut",     enabled = true, speed = 1.5,  bezier = "linear",       style = "fade" })
hl.animation({ leaf = "fadeLayersIn",  enabled = true, speed = 1.79, bezier = "almostLinear" })
hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = 1.39, bezier = "almostLinear" })
hl.animation({ leaf = "workspaces",    enabled = true, speed = 1.94, bezier = "almostLinear", style = "fade" })
hl.animation({ leaf = "workspacesIn",  enabled = true, speed = 1.21, bezier = "almostLinear", style = "fade" })
hl.animation({ leaf = "workspacesOut", enabled = true, speed = 1.94, bezier = "almostLinear", style = "fade" })
hl.animation({ leaf = "zoomFactor",    enabled = true, speed = 7,    bezier = "quick" })

hl.bind("Super_L",     hl.dsp.exec_cmd("hyprlauncher -t"), { release = true })
hl.bind("SUPER + R",   hl.dsp.exec_cmd("uwsm-app -- kitty"))
hl.bind("SUPER + E",   hl.dsp.exec_cmd("uwsm-app -- dolphin"))
hl.bind("SUPER + C",   hl.dsp.window.close())
hl.bind("SUPER + L",   hl.dsp.exec_cmd("~/.config/hypr/scripts/lock.sh"))
hl.bind("ALT + Shift_L",   hl.dsp.exec_cmd("~/.config/hypr/scripts/fcitx-group.sh"), { release = true })
hl.bind("SHIFT + Alt_L",   hl.dsp.exec_cmd("~/.config/hypr/scripts/fcitx-group.sh"), { release = true })
hl.bind("SUPER + F",   hl.dsp.window.float({ action = "toggle" }))
hl.bind("SUPER + H", function()
    hl.dispatch(hl.dsp.window.tag({ tag = "private" }))
    hl.exec_cmd("kill -USR1 $(cat $XDG_RUNTIME_DIR/private-audio.pid)")
    hl.exec_cmd("qs ipc call bar refresh")
end)
hl.bind("SUPER + V", function()
    local cursor  = hl.get_cursor_pos()
    local monitor = hl.get_monitor_at_cursor()
    hl.exec_cmd("qs ipc call clipboard toggle " .. math.floor(cursor.x - monitor.x) .. " " .. math.floor(cursor.y - monitor.y))
end)
hl.bind("SUPER + P",   hl.dsp.exec_cmd("uwsm-app -- kitty --class pulsemixer -e pulsemixer"))
hl.bind("SUPER + J",   hl.dsp.layout("togglesplit"))

hl.bind("SUPER + left",  hl.dsp.focus({ direction = "left" }))
hl.bind("SUPER + right", hl.dsp.focus({ direction = "right" }))
hl.bind("SUPER + up",    hl.dsp.focus({ direction = "up" }))
hl.bind("SUPER + down",  hl.dsp.focus({ direction = "down" }))

for i = 1, 10 do
    hl.bind("SUPER + " .. i % 10,         hl.dsp.focus({ workspace = i }))
    hl.bind("SUPER + SHIFT + " .. i % 10, hl.dsp.window.move({ workspace = i }))
end

hl.bind("SUPER + S",         hl.dsp.workspace.toggle_special("magic"))
hl.bind("SUPER + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }))

hl.bind("SUPER + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind("SUPER + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))
hl.bind("SUPER + mouse:272",  hl.dsp.window.drag(),   { mouse = true })
hl.bind("SUPER + mouse:273",  hl.dsp.window.resize(), { mouse = true })

hl.bind("Print", hl.dsp.exec_cmd("pidof satty || grim -t ppm - | satty -f - --fullscreen --no-window-decoration --initial-tool crop --early-exit --copy-command wl-copy --output-filename ~/Pictures/Screenshots/%Y-%m-%d_%H-%M-%S.png"))

hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),      { locked = true, repeating = true })
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),     { locked = true })
hl.bind("XF86AudioMicMute",      hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),   { locked = true })
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+"),                  { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-"),                  { locked = true, repeating = true })
hl.bind("XF86AudioNext",         hl.dsp.exec_cmd("playerctl next"),                                 { locked = true })
hl.bind("XF86AudioPause",        hl.dsp.exec_cmd("playerctl play-pause"),                           { locked = true })
hl.bind("XF86AudioPlay",         hl.dsp.exec_cmd("playerctl play-pause"),                           { locked = true })
hl.bind("XF86AudioPrev",         hl.dsp.exec_cmd("playerctl previous"),                             { locked = true })

hl.window_rule({
    name           = "suppress-maximize-events",
    match          = { class = ".*" },
    suppress_event = "maximize",
})

hl.window_rule({
    name     = "fix-xwayland-drags",
    match    = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
    no_focus = true,
})

hl.window_rule({
    name  = "move-hyprland-run",
    match = { class = "hyprland-run" },
    move  = "20 monitor_h-120",
    float = true,
})

hl.window_rule({
    name  = "private-telegram",
    match = { class = "org.telegram.desktop" },
    tag   = "+private",
})

hl.window_rule({
    name            = "private-window",
    match           = { tag = "private" },
    border_size     = 10,
    border_color    = "rgb(FF0000)",
    no_screen_share = true,
})

hl.window_rule({
    name         = "private-window-unfocused",
    match        = { tag = "private", focus = false },
    border_color = "rgb(FF0000)",
})

hl.window_rule({
    name    = "satty",
    match   = { class = "com.gabm.satty" },
    no_anim = true,
})

hl.window_rule({
    name   = "pulsemixer",
    match  = { class = "pulsemixer" },
    float  = true,
    size   = { 1248, 702 },
    center = true,
})
