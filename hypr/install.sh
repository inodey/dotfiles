#!/usr/bin/env bash
set -euo pipefail

if [[ $EUID -eq 0 ]]; then
    echo "run as your normal user" >&2
    exit 1
fi

PACMAN=(
    base-devel
    git
    hyprland
    xdg-desktop-portal-hyprland
    xdg-desktop-portal-gtk
    polkit
    hyprpolkitagent
    pipewire
    wireplumber
    pipewire-pulse
    qt6-wayland
    qt5-wayland
    uwsm
    gnome-keyring
    quickshell
    qt6-declarative
    qt6-svg
    qt6-5compat
    qt6-imageformats
    qt6-multimedia
    kitty
    dolphin
    hyprlauncher
    brightnessctl
    playerctl
    hyprpaper
    hyprlock
    satty
    grim
    pulsemixer
    ddcutil
    wl-clipboard
    cliphist
    jq
    mako
    libnotify
    fcitx5
    fcitx5-mozc
    fcitx5-qt
    fcitx5-configtool
    xdg-desktop-portal-kde
    gwenview
    imagemagick
    ttf-jetbrains-mono-nerd
    plasma-integration
    breeze
    breeze-cursors
    breeze-icons
    breeze-gtk
    ghostty
    hypridle
    hyprpicker
    hyprsunset
    hyprland-guiutils
    network-manager-applet
    nwg-look
    qt6ct
    noto-fonts
    noto-fonts-emoji
    noto-fonts-cjk
    nvidia-utils
    egl-wayland
    libva-nvidia-driver
    discord
    zed
    vlc
    vlc-plugins-all
)

AUR=(
    ttf-material-symbols-variable-git
    matugen-bin
    protonplus
    helium-browser-bin
    osu-lazer-tachyon-bin
)

sudo pacman -Sy --noconfirm
sudo pacman -S --needed --noconfirm "${PACMAN[@]}"

if ! command -v paru >/dev/null 2>&1; then
    build=$(mktemp -d)
    git clone https://aur.archlinux.org/paru.git "$build/paru"
    (cd "$build/paru" && makepkg -si --noconfirm)
    rm -rf "$build"
fi

paru -S --needed --noconfirm "${AUR[@]}"

src=$(mktemp -d)
trap 'rm -rf "$src"' EXIT
git clone -q https://github.com/inodey/dotfiles.git "$src"

sudo install -Dm755 "$src/system/osu-tachyon/osu-tachyon-unpack.sh" /usr/local/bin/osu-tachyon-unpack
sudo install -Dm644 "$src/system/osu-tachyon/osu-tachyon-unpack.hook" /etc/pacman.d/hooks/osu-tachyon-unpack.hook
sudo /usr/local/bin/osu-tachyon-unpack

osu_launcher="$HOME/.local/share/osu/set_vulkan.sh"
install -Dm755 "$src/osu/set_vulkan.sh" "$osu_launcher"
osu_desktop="$HOME/.local/share/applications/osu-lazer.desktop"
if [[ ! -f "$osu_desktop" ]]; then
    install -Dm644 /usr/share/applications/osu-lazer.desktop "$osu_desktop"
fi
if grep -q '^Exec=' "$osu_desktop"; then
    sed -i "s|^Exec=.*|Exec=$osu_launcher|" "$osu_desktop"
else
    printf 'Exec=%s\n' "$osu_launcher" >> "$osu_desktop"
fi

backup="$HOME/.config/dotfiles-backup-$(date +%Y%m%d-%H%M%S)"
while IFS= read -r f; do
    if [[ -e "$HOME/.config/$f" ]] && ! cmp -s "$src/$f" "$HOME/.config/$f"; then
        mkdir -p "$backup/$(dirname "$f")"
        mv "$HOME/.config/$f" "$backup/$f"
    fi
    mkdir -p "$HOME/.config/$(dirname "$f")"
    cp -a "$src/$f" "$HOME/.config/$f"
done < <(git -C "$src" ls-files | grep -vxF .gitignore | grep -vE '^(osu|system)/')

rm -rf "$src"
trap - EXIT

systemctl --user daemon-reload
systemctl --user enable --now pipewire.socket pipewire-pulse.socket wireplumber.service
systemctl --user enable hyprpaper.service hyprpolkitagent.service

if pacman -Qq bluez >/dev/null 2>&1; then
    sudo systemctl enable --now bluetooth
fi

gsettings set org.gnome.desktop.interface color-scheme prefer-dark
gsettings set org.gnome.desktop.interface gtk-theme Breeze
gsettings set org.gnome.desktop.interface icon-theme breeze-dark
gsettings set org.gnome.desktop.interface cursor-theme breeze_cursors
gsettings set org.gnome.desktop.interface cursor-size 24
gsettings set org.gnome.desktop.interface font-name "Noto Sans 10"
