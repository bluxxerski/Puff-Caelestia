-- Heavenly Little Guy: extra default Hyprland binds
hl.bind("SUPER + P", hl.dsp.window.pseudo())
hl.bind("SUPER + J", hl.dsp.layout("togglesplit"))

-- Windows-style screenshot to clipboard
hl.bind("SUPER + SHIFT + S", hl.dsp.exec_cmd("caelestia screenshot region -c"))

-- Let Foot handle its own translucent background; keep terminal text sharp.
hl.window_rule({ match = { class = "foot" }, opaque = false, opacity = "1.0 override" })

-- Firefox stays solid regardless of global window opacity.
hl.window_rule({ match = { class = "(?i)firefox" }, opacity = "1.0 override", opaque = true, no_blur = true })

-- Toggle the native Little Guy mascot without touching Caelestia.
hl.bind("SUPER + SHIFT + G", hl.dsp.exec_cmd(os.getenv("HOME") .. "/.config/quickshell/littleguy/Toggle-LittleGuy.sh"))

-- Approved monochrome launcher. Original Caelestia launcher: SUPER + SHIFT + R.
local monoLauncher = os.getenv("HOME") .. "/.config/quickshell/mono-launcher/toggle.sh"
hl.bind("SUPER + SUPER_L", hl.dsp.exec_cmd(monoLauncher), { release = true })
hl.bind("SUPER + R", hl.dsp.exec_cmd(monoLauncher))
hl.layer_rule({ match = { namespace = "mono-launcher" }, blur = true, animation = "fade" })

-- Approved workspace motion: pure horizontal slide, standard easing, 520ms.
hl.animation({ leaf = "workspaces", enabled = true, speed = 5.2, bezier = "standard", style = "slide" })

-- Compact bottom notifications: blur the glass, not its low-alpha shadow.
hl.layer_rule({ match = { namespace = "caelestia-pill-notifications" }, blur = true, ignore_alpha = 0.34, no_anim = true })

-- Theme and wallpaper picker.
hl.bind("SUPER + SHIFT + T", hl.dsp.exec_cmd("qs -c caelestia ipc call appearance toggle"))
hl.layer_rule({ match = { namespace = "caelestia-appearance" }, blur = true, no_anim = true })
