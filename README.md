# mousering – an action ring for any mouse on Linux

![mousering action ring](docs/cover.png)

Hold a mouse button, and a radial menu appears at the pointer. Move the mouse towards an item and
release the button to run it. A short tap still clicks the button normally, so you don't lose it.

- **Works with any mouse** that has a button to spare: the side buttons (back/forward), the
  middle button, or any extra button of a gaming mouse. No vendor tools or drivers are needed.
- **The ring**: a tilting 3D disc with a direction line, on 2–12 positions, as a full circle or
  an arc. Positions always stay mirror-symmetric to the vertical axis and evenly spaced.
- **Ring pages**: up to ten sets of items on one ring. While the ring is open, scroll the wheel
  (2 notches by default) to switch pages; it wraps around. Outside the ring the wheel scrolls as
  usual.
- **Graphical editor** (`mousering edit`) with a live preview:
  - Place items by clicking or dragging, and pick icons from your icon theme.
  - Change colors, transparency, sizes, shapes, labels and the 3D effect.
  - Style presets (Classic, Midnight, Glass, Neon, Minimal, Arc) restyle the ring and keep your
    items.
- **Modes**: save complete rings and switch between them in the editor, with
  `mousering mode NAME`, or straight from the ring (`@next-mode`).
- **Actions**:
  - key combos, mouse buttons, scrolling and shell commands
  - **your own scripts** from `~/.config/mousering/scripts/`
  - launching apps and opening URLs, files or folders
  - built-ins: lock screen, suspend, screenshots, dark mode, night light, do-not-disturb, media
    keys, workspaces and more
- **Pause** with one command, for example for games: `mousering pause`.

The daemon needs only Python ≥ 3.11 from the standard library. The editor uses GTK 4 and
libadwaita, which most desktops already have.

> Tested on GNOME 50 (Wayland). The ring display needs GNOME Shell 47–50, or – **experimental
> and untested** – a Wayland desktop with layer-shell such as KDE Plasma 6, Hyprland or Sway (see
> below). Without a display, the ring still works "blind".

## Install

```sh
git clone https://github.com/6Enigma429/mousering.git
cd mousering
./install.sh
```

`install.sh` asks for your password once to install a udev rule. It links the commands into
`~/.local/bin`, adds "Mouse Ring" to the app menu and starts the service. The default ring
button is the **forward side button**; change it in the editor under *Behavior*.

On **GNOME**, log out and back in once after the first install so GNOME Shell picks up the
extension, then run:

```sh
gnome-extensions enable mousering@mousering.local
```

The editor needs GTK 4 and libadwaita for Python. They are usually installed; if not:

```sh
sudo apt install python3-gi gir1.2-adw-1      # Debian / Ubuntu
sudo pacman -S python-gobject libadwaita      # Arch
sudo dnf install python3-gobject libadwaita   # Fedora
```

To remove everything again, run `./uninstall.sh`. Your settings in `~/.config/mousering` are kept.

### KDE Plasma and other desktops (experimental)

> ⚠️ Not tested yet. Feedback and bug reports from KDE, Hyprland or Sway users are very welcome.

There the ring is drawn by `mousering-overlay`, a small GTK 4 program using
[gtk4-layer-shell](https://github.com/wmww/gtk4-layer-shell). Install the library first:

```sh
sudo apt install gir1.2-gtk4layershell-1.0     # Debian / Ubuntu
sudo pacman -S gtk4-layer-shell                # Arch
sudo dnf install gtk4-layer-shell              # Fedora
```

`./install.sh` enables the overlay automatically when you are not on GNOME.

Known limitations:
- Wayland does not tell programs where the pointer is, so the ring appears in the **middle of
  the active screen** instead of at the pointer.
- On KDE the built-in actions use Plasma's own tools (Spectacle, KWin shortcuts,
  `plasma-apply-colorscheme`, …). "Notifications" does nothing there.
- The overlay needs about 40–70 MB of memory, which the GNOME extension does not.
- X11 sessions outside GNOME have no ring display.

## Usage

```text
mousering devices                    list mice, their buttons, and whether they are used
mousering watch                      show button presses live – to find the name of a button
mousering edit                       open the graphical editor ("Mouse Ring" in the app menu)
mousering mode [NAME|next|previous]  list saved ring modes, or switch to one
mousering pause                      pause / resume; while paused, mice behave exactly as before
mousering run [-v]                   run the daemon (normally done by the systemd service)
mousering init-config [--force]      write the default config
```

Tips:
- **Picking a button**: whatever you choose loses nothing – a short tap without movement still
  clicks it. Holding it longer than the *delay* (150 ms) opens the ring instead. If you hold that
  button for other things (for example middle-drag in a 3D program), choose another one.
- **Games**: `mousering pause` hands the mouse back completely. Bind it to a keyboard shortcut in
  your desktop settings to toggle it quickly.
- **Several mice**: every mouse that has the ring button is used. Limit it in `config.toml`.

## Configuration

Everything lives in `~/.config/mousering/` and is created on first start:

| File | Contents |
|---|---|
| `ring.toml` | The action ring. Easiest to change with `mousering edit`, which also restarts the service. |
| `config.toml` | Which mice to use (`[input] devices` / `exclude`, matched by part of the name). |
| `scripts/` | Your own scripts, selectable as actions. |
| `modes/` | Saved ring modes (same format as `ring.toml`). |

After editing a file by hand, run `systemctl --user restart mousering`.

```toml
# ring.toml
[ring]
button = "forward"           # back | forward | middle | right | BTN_… (see: mousering watch)
delay = 150                  # ms to hold before the ring appears (moving shows it at once)
settle = 100                 # ms after the press in which movement is ignored
tap = "click"                # short tap: the button's normal click – or any action, e.g. "@overview"

[ring.layout]
slots = 6                    # positions, mirror-symmetric to the vertical axis
shape = "arc"                # circle | arc

[[ring.items]]
slot   = 0
label  = "Lock"
icon   = "system-lock-screen-symbolic"
action = "@lock"

# a second page: hold the ring button and scroll to get here
[[ring.pages]]
name   = "Media"
layout = { slots = 4 }

[[ring.pages.items]]
slot   = 0
label  = "Play/Pause"
icon   = "media-playback-start-symbolic"
action = "@play-pause"
```

An action can be any of the following:

| Form | Example |
|---|---|
| Key combo | `"ctrl+shift+t"` |
| Built-in action | `"@lock"`, `"@dark-mode"`, `"@play-pause"`, `"@next-mode"` |
| Table with fields | `{ key = …, button = …, command = …, script = …, app = …, open = …, mode = …, scroll = … }` |

The editor lists all built-in actions.

## How it works

mousering opens each mouse via evdev and **grabs** it, so its events no longer reach the desktop
directly. It then forwards every event unchanged through a virtual copy of that mouse (made with
uinput) – except the ring button, and the movement and scrolling while that button is held. If
the daemon stops or crashes, the kernel releases the grab and the mouse works as before.

| Part | What it does |
|---|---|
| `mousering` | The daemon: finds mice (also ones plugged in later), grabs them, forwards their input, runs the ring and its actions. |
| `mousering-editor` | GTK 4 / libadwaita editor for `ring.toml`. It reuses the parsing code from `mousering` and can show the ring on screen for a quick check. |
| `gnome-extension/` | Listens on `$XDG_RUNTIME_DIR/mousering.sock` for JSON lines and draws the ring with St/Clutter. |
| `mousering-overlay` | Experimental ring display for layer-shell desktops (KDE Plasma, Hyprland, Sway). Same socket and protocol, drawn with GTK 4 and Cairo. |
| `70-mousering.rules` | Gives the logged-in user access to mice and `/dev/uinput` (`uaccess`). |

### Security

The udev rule lets programs of the logged-in user read **mice** (not keyboards) and create
virtual input devices via `/dev/uinput`. The latter is needed to pass the mouse through and to
type key combos. It also means any program running as you could type keystrokes. That is the
same access tools like ydotool or input-remapper need. If that is not acceptable for your
system, don't install the rule.

Mouse acceleration and other per-device settings: GNOME applies its mouse settings to every
mouse, so nothing changes. On KDE the virtual copy is a new device ("… (mousering)"), so you may
have to set its pointer speed once.

## License

MIT, see [LICENSE](LICENSE).
