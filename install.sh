#!/bin/sh
# Installs mousering for the current user:
#   udev rule (needs sudo) · commands in ~/.local/bin · systemd user service · ring display
#   (GNOME extension on GNOME, layer-shell overlay on KDE Plasma / Sway / Hyprland – experimental)
set -e
DIR=$(cd "$(dirname "$0")" && pwd)
if [ "$(id -u)" = 0 ]; then
    echo "Run this as your normal user (it asks for sudo itself)." >&2
    exit 1
fi

python3 -c 'import sys; sys.exit(sys.version_info < (3, 11))' || {
    echo "mousering needs Python 3.11 or newer." >&2; exit 1; }

echo "== udev rule → /etc/udev/rules.d/70-mousering.rules (access to mice and /dev/uinput)"
sudo install -m 644 "$DIR/70-mousering.rules" /etc/udev/rules.d/70-mousering.rules
sudo modprobe uinput
sudo udevadm control --reload-rules
sudo udevadm trigger --subsystem-match=input --subsystem-match=misc --action=change
sudo udevadm settle

echo "== commands → ~/.local/bin"
mkdir -p "$HOME/.local/bin" "$HOME/.config/systemd/user" "$HOME/.local/share/applications"
for f in mousering mousering-editor mousering-overlay; do ln -sf "$DIR/$f" "$HOME/.local/bin/$f"; done
sed "s|@DIR@|$DIR|" "$DIR/mousering-editor.desktop.in" > "$HOME/.local/share/applications/mousering-editor.desktop"

echo "== systemd user service"
ln -sf "$DIR/mousering.service" "$HOME/.config/systemd/user/mousering.service"
ln -sf "$DIR/mousering-overlay.service" "$HOME/.config/systemd/user/mousering-overlay.service"
systemctl --user daemon-reload

case "${XDG_CURRENT_DESKTOP:-}" in
  *GNOME*)
    echo "== GNOME extension (draws the ring)"
    mkdir -p "$HOME/.local/share/gnome-shell/extensions"
    ln -sfn "$DIR/gnome-extension" "$HOME/.local/share/gnome-shell/extensions/mousering@mousering.local"
    gnome-extensions enable mousering@mousering.local 2>/dev/null && EXT=ok || EXT=later ;;
  *)
    echo "== ring overlay for ${XDG_CURRENT_DESKTOP:-this desktop} (experimental)"
    if ! python3 -c 'import gi; gi.require_version("Gtk4LayerShell", "1.0")' 2>/dev/null; then
        echo "   needs gtk4-layer-shell:  Debian/Ubuntu: sudo apt install gir1.2-gtk4layershell-1.0"
        echo "                            Arch: sudo pacman -S gtk4-layer-shell · Fedora: sudo dnf install gtk4-layer-shell"
    fi
    systemctl --user enable --now mousering-overlay || true ;;
esac

echo "== starting mousering"
"$DIR/mousering" init-config 2>/dev/null || true
systemctl --user enable --now mousering
systemctl --user restart mousering

echo
echo "Done. Hold the forward side button of your mouse, move towards an item, release."
echo "  change the ring:   mousering edit   (or \"Mouse Ring\" in the app menu)"
echo "  which mice/buttons: mousering devices · mousering watch"
echo "  pause (games):     mousering pause"
if [ "${EXT:-}" = later ]; then
    echo
    echo "GNOME: log out and back in once, then run:  gnome-extensions enable mousering@mousering.local"
    echo "       (until then the ring works, but is invisible)"
fi
