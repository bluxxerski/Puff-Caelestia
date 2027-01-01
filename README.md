# Puff Caelestia

A monochrome, animated Hyprland/Caelestia rice. Original Little Guy artwork, native shell customizations, and a live appearance picker.

**Upstream:** [Caelestia Shell](https://github.com/caelestia-dots/shell) and [Caelestia dots](https://github.com/caelestia-dots/caelestia). This is an unofficial configuration overlay, not a replacement for the upstream shell or a Linux distribution. Modified source is distributed under GPL-3.0; see LICENSE. Credit to the Caelestia contributors for the original design and shell. Customizer artwork and code are included as part of this project.

## Features

- Animated, searchable app launcher with dual-monitor background blur and a fallback to the stock launcher
- Morphing, draggable volume and brightness controls
- Pure horizontal 520 ms workspace transition
- Compact bottom-up frosted notification pills and retained notification history
- Appearance picker with custom hex, red, orange, yellow, green, blue, purple and white, each in dark and light mode
- Six animated/still Little Guy wallpapers, optional animated lock-screen avatar
- Performance dashboard, original illustrated cursor set, local Ollama desktop mascot

### Design previews
These are illustrative GIF-concept frames, not photos of a private desktop.

![Launcher concept](previews/launcher.png)
![Quick controls concept](previews/quick-controls.png)
![Appearance dark](previews/appearance-dark.png)
![Appearance light](previews/appearance-light.png)

## Compatible setup

Built on Arch Linux with Hyprland's Lua configuration, Caelestia Shell 2.7.0, Caelestia CLI/lib 0.1.0, and Quickshell. Install the upstream shell and dotfiles first. Have Python 3, a C++23 compiler, pkg-config, Qt6 Core/Gui development headers, and the installed Caelestia library. Optional apps: Foot, Firefox, Thunar, micro, qalc, Fastfetch, and Ollama. No sudo is used by this overlay installer. This version's actual UI was tested on the creator's running Arch setup; the sanitized package is staged-tested, not a clean-distro installer.

## Install

Read the changes before applying them. Back up your current rice. Monitor configurations and local app settings are deliberately not included.

    python3 install.py --dry-run

When satisfied, install the overlay into your home directory:

    python3 install.py --apply

The installer backs up every overwritten file, builds the native color helper from source, and prepares the 16 palettes. It installs the wallpaper files but does not replace your current wallpaper or restart the session automatically. Then run:

    hyprctl reload
    caelestia shell restart -d

Use Super+Shift+T to choose the White/Dark preset and a wallpaper. To opt into the animated lock avatar, run the installer with --avatar (existing .face is backed up). Little Guy is started manually and talks only to your own Ollama server on localhost; install a supported model separately.

## Shortcuts

- Super / Super+R: animated launcher
- Super+Shift+R: original Caelestia launcher
- Super+Shift+T: Appearance
- Super+Shift+G: Little Guy mascot
- Super+1 / 2 / 3: workspace switching
- Hover middle right edge: volume/brightness
- Super+Shift+S: region screenshot to clipboard

## Privacy

No personal accounts, home-directory identities, machine-specific display configuration, cloud/SSH credentials, notification/chat databases, or Ollama models are shipped. The original illustrated unavailable cursor is used instead of a third-party meme image. The public launcher uses a generic ChatGPT icon rather than a private profile avatar.

## License

GPL-3.0. Upstream notices remain applicable to their respective files. See LICENSE and the upstream projects linked above. The C++ appearance palette helper is provided in source form.
