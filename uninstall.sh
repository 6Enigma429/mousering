#!/bin/sh
# Removes everything install.sh set up. Your ring settings in ~/.config/mousering are kept
# (delete that folder yourself if you want them gone).
set -e
systemctl --user disable --now mousering mousering-overlay 2>/dev/null || true
rm -f "$HOME/.config/systemd/user/mousering.service" "$HOME/.config/systemd/user/mousering-overlay.service"
systemctl --user daemon-reload
gnome-extensions disable mousering@mousering.local 2>/dev/null || true
rm -f "$HOME/.local/share/gnome-shell/extensions/mousering@mousering.local"
rm -f "$HOME/.local/bin/mousering" "$HOME/.local/bin/mousering-editor" "$HOME/.local/bin/mousering-overlay"
rm -f "$HOME/.local/share/applications/mousering-editor.desktop"
if [ -f /etc/udev/rules.d/70-mousering.rules ]; then
    echo "== removing the udev rule (sudo)"
    sudo rm -f /etc/udev/rules.d/70-mousering.rules
    sudo udevadm control --reload-rules
fi
echo "mousering removed. Settings kept in ~/.config/mousering"
