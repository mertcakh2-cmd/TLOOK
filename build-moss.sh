#!/bin/bash
# ===================== MOSS LINUX BUILDER =====================
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "run as root"; exit 1; }
OUT="$PWD"
B=/tmp/moss-build
export DEBIAN_FRONTEND=noninteractive

apt-get update
apt-get install -y live-build librsvg2-bin debootstrap xorriso squashfs-tools \
  ca-certificates dosfstools mtools cpio xz-utils gnupg \
  grub-pc-bin grub-efi-amd64-bin syslinux syslinux-common isolinux

rm -rf "$B"; mkdir -p "$B"; cd "$B"

lb config \
  --distribution trixie \
  --architectures amd64 \
  --archive-areas "main contrib non-free non-free-firmware" \
  --debian-installer none \
  --binary-images iso-hybrid \
  --bootloaders "syslinux,grub-efi" \
  --iso-application "Moss Linux" \
  --iso-publisher "Moss Linux" \
  --iso-volume "MOSS_LINUX" \
  --image-name moss-linux \
  --memtest none \
  --apt-indices false \
  --linux-flavours amd64 \
  --bootappend-live "boot=live components quiet username=moss hostname=moss locales=en_US.UTF-8 keyboard-layouts=us"

# ---------------- packages ----------------
mkdir -p config/package-lists
cat > config/package-lists/moss.list.chroot <<'PKG'
hyprland
xdg-desktop-portal-hyprland
xdg-desktop-portal-gtk
xwayland
waybar
wofi
foot
mako-notifier
swaybg
swaylock
grim
slurp
wl-clipboard
cliphist
brightnessctl
playerctl
pipewire
pipewire-pulse
wireplumber
pavucontrol
network-manager
network-manager-gnome
bluez
blueman
thunar
gvfs
gvfs-backends
udisks2
firefox-esr
mousepad
lxqt-policykit
polkitd
pkexec
xdg-user-dirs
dbus-user-session
dconf-gsettings-backend
gsettings-desktop-schemas
adwaita-icon-theme
papirus-icon-theme
fonts-inter
fonts-jetbrains-mono
fonts-font-awesome
fonts-noto-core
fonts-noto-color-emoji
fonts-dejavu-core
librsvg2-bin
python3
mesa-vulkan-drivers
libgl1-mesa-dri
qt6-wayland
qtwayland5
calamares
calamares-settings-debian
sudo
firmware-linux
firmware-misc-nonfree
firmware-iwlwifi
firmware-realtek
git
curl
wget
nano
htop
fastfetch
unzip
zip
bash-completion
PKG

# ---------------- directories ----------------
INC=config/includes.chroot
SK=$INC/etc/skel
mkdir -p $SK/.config/{hypr,waybar,wofi,moss/templates} $SK/Pictures $SK/Downloads
mkdir -p $INC/usr/local/bin $INC/usr/local/sbin
mkdir -p $INC/usr/share/grub/themes/moss/icons $INC/etc/default/grub.d
mkdir -p $INC/etc/systemd/system/getty@tty1.service.d
mkdir -p $INC/usr/share/icons/hicolor/scalable/apps $INC/usr/share/pixmaps
mkdir -p config/hooks/live
A=/tmp/moss-assets; rm -rf $A; mkdir -p $A

# ---------------- logo + boot art (SVG -> PNG) ----------------
cat > $A/logo.svg <<'SVG'
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 256 256">
<defs><linearGradient id="g" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#a8d38d"/><stop offset="1" stop-color="#3f7a2d"/></linearGradient></defs>
<rect width="256" height="256" rx="64" fill="url(#g)"/>
<path d="M128 40c-52 20-76 66-60 112 8 22 28 40 60 56 32-16 52-34 60-56 16-46-8-92-60-112z" fill="#0c2000" opacity=".9"/>
<path d="M128 70v128M128 110l-30-22M128 140l36-26M128 168l-28-20" stroke="#a8d38d" stroke-width="10" stroke-linecap="round" fill="none"/>
</svg>
SVG
cat > $A/bg.svg <<'SVG'
<svg xmlns="http://www.w3.org/2000/svg" width="1920" height="1080" viewBox="0 0 1920 1080">
<defs>
<linearGradient id="bg" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#0d1608"/><stop offset="1" stop-color="#1c2b14"/></linearGradient>
<filter id="b" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="110"/></filter>
</defs>
<rect width="1920" height="1080" fill="url(#bg)"/>
<g filter="url(#b)" opacity=".8">
<circle cx="1550" cy="220" r="330" fill="#2f4a22"/>
<circle cx="350" cy="900" r="380" fill="#3b5a2a"/>
<circle cx="980" cy="560" r="200" fill="#27401c" opacity=".7"/>
</g>
</svg>
SVG
cat > $A/sel.svg <<'SVG'
<svg xmlns="http://www.w3.org/2000/svg" width="8" height="8"><rect width="8" height="8" fill="#a8d38d"/></svg>
SVG
cat > $A/splash.svg <<'SVG'
<svg xmlns="http://www.w3.org/2000/svg" width="640" height="480" viewBox="0 0 640 480">
<rect width="640" height="480" fill="#12200c"/>
<circle cx="560" cy="60" r="140" fill="#2f4a22" opacity=".6"/>
<circle cx="80" cy="440" r="160" fill="#3b5a2a" opacity=".5"/>
<g transform="translate(272 40) scale(.38)"><rect width="256" height="256" rx="64" fill="#a8d38d"/><path d="M128 40c-52 20-76 66-60 112 8 22 28 40 60 56 32-16 52-34 60-56 16-46-8-92-60-112z" fill="#0c2000"/></g>
</svg>
SVG
rsvg-convert -w 128 -h 128 $A/logo.svg -o $A/logo.png
rsvg-convert -w 48 -h 48 $A/logo.svg -o $A/moss.png
rsvg-convert -w 1920 -h 1080 $A/bg.svg -o $A/background.png
rsvg-convert -w 8 -h 8 $A/sel.svg -o $A/select_c.png
rsvg-convert -w 640 -h 480 $A/splash.svg -o $A/splash.png

# system icon
cp $A/logo.svg $INC/usr/share/icons/hicolor/scalable/apps/moss-linux.svg
cp $A/logo.png $INC/usr/share/pixmaps/moss-logo.png

# ---------------- GRUB theme (installed system) ----------------
cat > $A/theme.txt <<'THEME'
title-text: ""
desktop-image: "background.png"
desktop-color: "#0d1608"
terminal-font: "Unifont Regular 16"
message-font: "Unifont Regular 16"
message-color: "#c1d2b8"
message-bg-color: "#1c2b14"

+ image {
    left = 50%-64
    top = 10%
    width = 128
    height = 128
    file = "logo.png"
}

+ label {
    left = 0
    top = 10%+145
    width = 100%
    align = "center"
    text = "Moss Linux"
    font = "Unifont Regular 16"
    color = "#a8d38d"
}

+ boot_menu {
    left = 50%-300
    top = 40%
    width = 600
    height = 42%
    item_font = "Unifont Regular 16"
    item_color = "#c1d2b8"
    selected_item_font = "Unifont Regular 16"
    selected_item_color = "#0c2000"
    item_height = 40
    item_padding = 12
    item_spacing = 8
    item_icon_space = 12
    icon_width = 32
    icon_height = 32
    selected_item_pixmap_style = "select_*.png"
    scrollbar = false
}

+ label {
    id = "__timeout__"
    left = 0
    top = 92%
    width = 100%
    align = "center"
    text = "Booting in %d seconds"
    font = "Unifont Regular 16"
    color = "#c1d2b8"
}
THEME
T=$INC/usr/share/grub/themes/moss
cp $A/theme.txt $A/background.png $A/logo.png $A/select_c.png $T/
cp $A/moss.png $T/icons/moss.png
cat > $INC/etc/default/grub.d/99-moss.cfg <<'G'
GRUB_DISTRIBUTOR="Moss"
GRUB_THEME="/usr/share/grub/themes/moss/theme.txt"
GRUB_GFXMODE=auto
GRUB_TIMEOUT=5
GRUB_CMDLINE_LINUX_DEFAULT="quiet"
G

# ---------------- GRUB + syslinux theme (live ISO) ----------------
mkdir -p config/bootloaders
cp -r /usr/share/live/build/bootloaders/* config/bootloaders/
if [ -d config/bootloaders/grub-pc ]; then
  mkdir -p config/bootloaders/grub-pc/live-theme
  cp $A/theme.txt $A/background.png $A/logo.png $A/select_c.png config/bootloaders/grub-pc/live-theme/
fi
[ -d config/bootloaders/isolinux ] && cp $A/splash.png config/bootloaders/isolinux/splash.png
grep -rlI "Debian GNU/Linux" config/bootloaders 2>/dev/null | xargs -r sed -i 's#Debian GNU/Linux#Moss Linux#g' || true
grep -rlI "Debian Live" config/bootloaders 2>/dev/null | xargs -r sed -i 's#Debian Live#Moss Linux Live#g' || true

# ---------------- autologin (live only) ----------------
cat > $INC/usr/local/sbin/moss-getty <<'S'
#!/bin/sh
if grep -qw 'boot=live' /proc/cmdline; then
  exec /sbin/agetty --autologin moss --noclear "$1" "$2"
else
  exec /sbin/agetty -o '-p -- \\u' --noclear "$1" "$2"
fi
S
cat > $INC/etc/systemd/system/getty@tty1.service.d/autologin.conf <<'S'
[Unit]
After=live-config.service
[Service]
ExecStart=
ExecStart=-/usr/local/sbin/moss-getty %I $TERM
S

cat > $SK/.bash_profile <<'S'
[ -f ~/.profile ] && . ~/.profile
if [ -z "$WAYLAND_DISPLAY" ] && [ "$(tty)" = "/dev/tty1" ]; then
  export XDG_SESSION_TYPE=wayland XDG_CURRENT_DESKTOP=Hyprland XDG_SESSION_DESKTOP=Hyprland
  export WLR_RENDERER_ALLOW_SOFTWARE=1 WLR_NO_HARDWARE_CURSORS=1
  exec Hyprland
fi
S

# ---------------- Hyprland config ----------------
cat > $SK/.config/hypr/hyprland.conf <<'S'
# Moss Linux — edit freely. Colors/gaps/radius come from moss-theme.
source = ~/.config/hypr/moss-colors.conf

monitor = ,preferred,auto,1

$mod = SUPER
$term = foot
$files = thunar
$browser = firefox-esr
$menu = wofi --show drun

exec-once = swaybg -i ~/.local/share/moss/wall.png -m fill
exec-once = waybar
exec-once = mako
exec-once = lxqt-policykit-agent
exec-once = nm-applet --indicator
exec-once = wl-paste --watch cliphist store
exec-once = dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP

env = XCURSOR_SIZE,24
env = QT_QPA_PLATFORM,wayland;xcb
env = MOZ_ENABLE_WAYLAND,1

input {
    kb_layout = us
    follow_mouse = 1
    touchpad {
        natural_scroll = true
        tap-to-click = true
    }
}

general {
    gaps_in = 5
    gaps_out = $mossGap
    border_size = 2
    col.active_border = $mossA $mossB 45deg
    col.inactive_border = $mossEdge
    layout = dwindle
    resize_on_border = true
}

decoration {
    rounding = $mossRad
    active_opacity = 1.0
    inactive_opacity = 0.96
    drop_shadow = true
    shadow_range = 24
    shadow_render_power = 3
    col.shadow = rgba(00000066)
    blur {
        enabled = true
        size = 8
        passes = 3
        vibrancy = 0.2
    }
}

animations {
    enabled = true
    bezier = emphasized, 0.2, 0.0, 0.0, 1.0
    bezier = decel, 0.05, 0.7, 0.1, 1.0
    bezier = accel, 0.3, 0.0, 0.8, 0.15
    animation = windows, 1, 5, emphasized, popin 85%
    animation = windowsOut, 1, 4, accel, popin 85%
    animation = fade, 1, 5, decel
    animation = layers, 1, 4, decel, slide
    animation = border, 1, 8, default
    animation = workspaces, 1, 6, emphasized, slide
}

dwindle {
    pseudotile = true
    preserve_split = true
}

misc {
    disable_hyprland_logo = true
    disable_splash_rendering = true
    force_default_wallpaper = 0
    vfr = true
}

windowrulev2 = float, class:^(pavucontrol)$
windowrulev2 = float, class:^(nm-connection-editor)$
windowrulev2 = float, class:^(blueman-manager)$
windowrulev2 = float, class:^(calamares)$
windowrulev2 = float, class:^(org.freedesktop.impl.portal.desktop.gtk)$
layerrule = blur, wofi
layerrule = ignorezero, wofi

bind = $mod, Return, exec, $term
bind = $mod, D, exec, $menu
bind = $mod, Space, exec, $menu
bind = $mod, E, exec, $files
bind = $mod, B, exec, $browser
bind = $mod, comma, exec, moss-center
bind = $mod, I, exec, moss-install
bind = $mod, C, exec, cliphist list | wofi --dmenu | cliphist decode | wl-copy
bind = $mod, Q, killactive
bind = $mod, F, fullscreen
bind = $mod, V, togglefloating
bind = $mod, J, togglesplit
bind = $mod, L, exec, swaylock -f
bind = $mod SHIFT, R, exec, hyprctl reload
bind = $mod SHIFT, E, exit
bind = , Print, exec, moss-shot
bind = $mod, left, movefocus, l
bind = $mod, right, movefocus, r
bind = $mod, up, movefocus, u
bind = $mod, down, movefocus, d
bind = $mod SHIFT, left, movewindow, l
bind = $mod SHIFT, right, movewindow, r
bind = $mod SHIFT, up, movewindow, u
bind = $mod SHIFT, down, movewindow, d
bind = $mod, mouse_down, workspace, e+1
bind = $mod, mouse_up, workspace, e-1
bindm = $mod, mouse:272, movewindow
bindm = $mod, mouse:273, resizewindow
bindel = , XF86AudioRaiseVolume, exec, wpctl set-volume -l 1.5 @DEFAULT_AUDIO_SINK@ 5%+
bindel = , XF86AudioLowerVolume, exec, wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-
bindl = , XF86AudioMute, exec, wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle
bindel = , XF86MonBrightnessUp, exec, brightnessctl set 5%+
bindel = , XF86MonBrightnessDown, exec, brightnessctl set 5%-
bindl = , XF86AudioPlay, exec, playerctl play-pause
bindl = , XF86AudioNext, exec, playerctl next
bindl = , XF86AudioPrev, exec, playerctl previous
S
for i in 1 2 3 4 5 6 7 8 9; do
  echo "bind = \$mod, $i, workspace, $i"
  echo "bind = \$mod SHIFT, $i, movetoworkspace, $i"
done >> $SK/.config/hypr/hyprland.conf

# ---------------- Waybar config ----------------
cat > $SK/.config/waybar/config <<'S'
{
  "layer": "top",
  "position": "top",
  "height": 42,
  "margin-top": 8,
  "margin-left": 12,
  "margin-right": 12,
  "spacing": 6,
  "modules-left": ["custom/moss", "hyprland/workspaces", "hyprland/window"],
  "modules-center": ["clock"],
  "modules-right": ["tray", "pulseaudio", "network", "battery", "custom/center"],
  "custom/moss": { "format": "\uf06c", "tooltip": false, "on-click": "wofi --show drun" },
  "hyprland/workspaces": { "format": "{id}", "on-click": "activate", "persistent-workspaces": { "*": 5 } },
  "hyprland/window": { "max-length": 40, "separate-outputs": true },
  "clock": { "format": "{:%a %d %b   %H:%M}", "tooltip-format": "<tt>{calendar}</tt>" },
  "tray": { "spacing": 10 },
  "pulseaudio": {
    "format": "{icon} {volume}%",
    "format-muted": "\uf026 muted",
    "format-icons": { "default": ["\uf027", "\uf028"] },
    "on-click": "pavucontrol"
  },
  "network": {
    "format-wifi": "\uf1eb {essid}",
    "format-ethernet": "\uf0e8 wired",
    "format-disconnected": "\uf071 offline",
    "on-click": "nm-connection-editor"
  },
  "battery": {
    "format": "{icon} {capacity}%",
    "format-icons": ["\uf244", "\uf243", "\uf242", "\uf241", "\uf240"]
  },
  "custom/center": { "format": "\uf013", "tooltip": false, "on-click": "moss-center" }
}
S

cat > $SK/.config/wofi/config <<'S'
show=drun
width=520
height=460
location=center
prompt=Search
allow_images=true
image_size=32
insensitive=true
no_actions=true
gtk_dark=true
S

# ---------------- Material 3 theme engine ----------------
cat > $INC/usr/local/bin/moss-theme <<'PY'
#!/usr/bin/env python3
"""moss-theme: Material 3 theming engine for Moss Linux.
  moss-theme preset ocean | seed "#ff7043" | dark | light | radius 28 | gaps 16 | font Roboto | mono "Fira Code"
  moss-theme list | show | apply
Any file in ~/.config/moss/templates is rendered with {{role}} / {{role.hex}} / {{setting}}.
Header lines: #moss-target: path  #moss-run: cmd  #moss-reload: cmd"""
import colorsys, json, os, re, subprocess, sys

HOME = os.path.expanduser("~")
CFG = os.path.join(HOME, ".config", "moss")
SETTINGS = os.path.join(CFG, "settings.json")
TPL = os.path.join(CFG, "templates")
DEFAULTS = {"seed": "#6b9a4b", "mode": "dark", "radius": 18, "gaps": 10, "font": "Inter", "mono": "JetBrains Mono"}
PRESETS = {"moss": "#6b9a4b", "ocean": "#2f7fc1", "sakura": "#d9618f", "amber": "#d9962b",
           "grape": "#8a5bd1", "mint": "#2fbf94", "crimson": "#d9453d", "slate": "#6a7a8c"}

# role: (palette, dark tone, light tone)
ROLES = {
 "primary": ("P", 80, 40), "on_primary": ("P", 20, 100), "primary_container": ("P", 30, 90), "on_primary_container": ("P", 90, 10),
 "secondary": ("S", 80, 40), "on_secondary": ("S", 20, 100), "secondary_container": ("S", 30, 90), "on_secondary_container": ("S", 90, 10),
 "tertiary": ("T", 80, 40), "on_tertiary": ("T", 20, 100), "tertiary_container": ("T", 30, 90), "on_tertiary_container": ("T", 90, 10),
 "error": ("E", 80, 40), "on_error": ("E", 20, 100), "error_container": ("E", 30, 90), "on_error_container": ("E", 90, 10),
 "background": ("N", 6, 98), "on_background": ("N", 90, 10), "surface": ("N", 6, 98), "on_surface": ("N", 90, 10),
 "surface_variant": ("V", 30, 90), "on_surface_variant": ("V", 80, 30),
 "surface_container_low": ("N", 10, 96), "surface_container": ("N", 12, 94),
 "surface_container_high": ("N", 17, 92), "surface_container_highest": ("N", 22, 90),
 "outline": ("V", 60, 50), "outline_variant": ("V", 30, 80),
 "inverse_surface": ("N", 90, 20), "inverse_on_surface": ("N", 20, 95), "inverse_primary": ("P", 40, 80),
 "shadow": ("N", 0, 0),
}

def tone(h, s, t):
    r, g, b = colorsys.hls_to_rgb(h % 1.0, min(max(t, 0), 100) / 100.0, min(max(s, 0), 1))
    return "#%02x%02x%02x" % (round(r * 255), round(g * 255), round(b * 255))

def palette(seed, mode):
    x = seed.lstrip("#")
    r, g, b = [int(x[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    h, l, s = colorsys.rgb_to_hls(r, g, b)
    sp = min(max(s, 0.35), 0.75)
    pal = {"P": (h, sp), "S": (h, sp * 0.3), "T": (h + 1 / 6, sp * 0.7), "N": (h, 0.06), "V": (h, 0.11), "E": (0.01, 0.7)}
    out = {}
    for role, (p, d, li) in ROLES.items():
        hh, ss = pal[p]
        out[role] = tone(hh, ss, d if mode == "dark" else li)
    return out

def norm_hex(v):
    v = v.strip().lstrip("#").lower()
    if not re.fullmatch(r"[0-9a-f]{6}", v):
        sys.exit("bad color, use #rrggbb")
    return "#" + v

def render(txt, ctx):
    def f(m):
        v = str(ctx.get(m.group(1), m.group(0)))
        return v.lstrip("#") if m.group(2) else v
    return re.sub(r"\{\{(\w+)(\.hex)?\}\}", f, txt)

def load():
    s = dict(DEFAULTS)
    try:
        s.update(json.load(open(SETTINGS)))
    except Exception:
        pass
    return s

def save(s):
    os.makedirs(CFG, exist_ok=True)
    json.dump(s, open(SETTINGS, "w"), indent=2)

def apply(s):
    dark = s["mode"] == "dark"
    ctx = dict(s)
    ctx.update(palette(s["seed"], s["mode"]))
    ctx.update({"gtk_dark": "1" if dark else "0", "icons": "Papirus-Dark" if dark else "Papirus-Light",
                "scheme": "prefer-dark" if dark else "prefer-light"})
    runs, reloads = [], []
    for name in sorted(os.listdir(TPL)):
        p = os.path.join(TPL, name)
        if not os.path.isfile(p):
            continue
        targets, body, head = [], [], True
        for line in open(p).read().splitlines():
            if head and line.startswith("#moss-"):
                k, _, v = line[6:].partition(":")
                v = v.strip()
                if k == "target": targets.append(os.path.expanduser(v))
                elif k == "run": runs.append(render(v, ctx))
                elif k == "reload": reloads.append(render(v, ctx))
                continue
            head = False
            body.append(line)
        out = render("\n".join(body) + "\n", ctx)
        for t in targets:
            os.makedirs(os.path.dirname(t), exist_ok=True)
            open(t, "w").write(out)
    for c in runs:
        subprocess.run(["sh", "-c", c], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    if not os.environ.get("MOSS_NO_RELOAD"):
        for c in reloads:
            subprocess.Popen(["sh", "-c", c], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)

def main():
    a = sys.argv[1:]
    s = load()
    if a[:1] == ["list"]:
        print("\n".join(PRESETS)); return
    if a[:1] == ["show"]:
        print(json.dumps(s, indent=2)); return
    i = 0
    while i < len(a):
        k = a[i]
        if k == "apply": i += 1; continue
        if k.startswith("#"): s["seed"] = norm_hex(k); i += 1; continue
        if k in ("dark", "light"): s["mode"] = k; i += 1; continue
        if k in PRESETS: s["seed"] = PRESETS[k]; i += 1; continue
        if i + 1 >= len(a): sys.exit(__doc__)
        v = a[i + 1]
        if k == "preset": s["seed"] = PRESETS.get(v) or sys.exit("unknown preset")
        elif k == "seed": s["seed"] = norm_hex(v)
        elif k == "mode": s["mode"] = v
        elif k in ("radius", "gaps"): s[k] = int(v)
        elif k in ("font", "mono"): s[k] = v
        else: sys.exit(__doc__)
        i += 2
    save(s)
    apply(s)

main()
PY

# ---------------- theme templates ----------------
TP=$SK/.config/moss/templates

cat > $TP/00-wallpaper.svg <<'T'
#moss-target: ~/.local/share/moss/wall.svg
#moss-run: rsvg-convert -w 2560 -h 1440 "$HOME/.local/share/moss/wall.svg" -o "$HOME/.local/share/moss/wall.png"
#moss-reload: pkill swaybg; exec swaybg -i "$HOME/.local/share/moss/wall.png" -m fill
<svg xmlns="http://www.w3.org/2000/svg" width="2560" height="1440" viewBox="0 0 2560 1440">
<defs>
<linearGradient id="bg" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="{{surface}}"/><stop offset="1" stop-color="{{surface_container_high}}"/></linearGradient>
<filter id="b" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="140"/></filter>
</defs>
<rect width="2560" height="1440" fill="url(#bg)"/>
<g filter="url(#b)" opacity=".85">
<circle cx="2000" cy="300" r="420" fill="{{primary_container}}"/>
<circle cx="500" cy="1200" r="480" fill="{{tertiary_container}}"/>
<circle cx="1300" cy="760" r="260" fill="{{secondary_container}}" opacity=".6"/>
</g>
<g transform="translate(1090 520) scale(1.4)" opacity=".12"><path d="M128 40c-52 20-76 66-60 112 8 22 28 40 60 56 32-16 52-34 60-56 16-46-8-92-60-112z" fill="{{primary}}"/></g>
</svg>
T

cat > $TP/10-hypr.conf <<'T'
#moss-target: ~/.config/hypr/moss-colors.conf
#moss-reload: hyprctl reload
$mossA = rgb({{primary.hex}})
$mossB = rgb({{tertiary.hex}})
$mossEdge = rgb({{outline_variant.hex}})
$mossGap = {{gaps}}
$mossRad = {{radius}}
T

cat > $TP/20-waybar.css <<'T'
#moss-target: ~/.config/waybar/style.css
#moss-reload: pkill -SIGUSR2 waybar
* { font-family: "{{font}}", "FontAwesome"; font-size: 14px; border: none; min-height: 0; }
window#waybar { background: transparent; color: {{on_surface}}; }
#workspaces, #clock, #window, #tray, #pulseaudio, #network, #battery, #custom-moss, #custom-center {
  background: {{surface_container}}; color: {{on_surface}}; border-radius: {{radius}}px; padding: 0 16px; margin: 0 3px;
}
window#waybar.empty #window { background: transparent; padding: 0; margin: 0; }
#custom-moss { background: {{primary}}; color: {{on_primary}}; font-size: 18px; padding: 0 18px; }
#workspaces { padding: 0 4px; }
#workspaces button { padding: 0 10px; margin: 4px 2px; border-radius: {{radius}}px; color: {{on_surface_variant}}; background: transparent; transition: all .25s cubic-bezier(.2,0,0,1); }
#workspaces button.active { background: {{primary_container}}; color: {{on_primary_container}}; }
#workspaces button:hover { background: {{surface_container_highest}}; }
#clock { background: {{secondary_container}}; color: {{on_secondary_container}}; font-weight: 600; }
#pulseaudio { color: {{tertiary}}; }
#network.disconnected, #pulseaudio.muted { color: {{error}}; }
#battery.charging { color: {{primary}}; }
#battery.critical:not(.charging) { background: {{error_container}}; color: {{on_error_container}}; }
tooltip { background: {{surface_container_high}}; border-radius: {{radius}}px; }
tooltip label { color: {{on_surface}}; }
T

cat > $TP/30-wofi.css <<'T'
#moss-target: ~/.config/wofi/style.css
window { margin: 0; background-color: transparent; font-family: "{{font}}"; font-size: 15px; }
#outer-box { margin: 0; padding: 0; background-color: {{surface_container}}; border-radius: {{radius}}px; border: 1px solid {{outline_variant}}; }
#input { margin: 12px; padding: 12px 16px; border: none; box-shadow: none; border-radius: {{radius}}px; background-color: {{surface_container_highest}}; color: {{on_surface}}; }
#inner-box { margin: 0 12px 12px 12px; background: transparent; }
#scroll { margin: 0; }
#entry { padding: 10px 14px; margin: 2px 0; border-radius: {{radius}}px; color: {{on_surface}}; }
#entry:selected { background-color: {{primary_container}}; }
#text { margin-left: 12px; color: {{on_surface}}; }
#entry:selected #text { color: {{on_primary_container}}; }
T

cat > $TP/40-foot.ini <<'T'
#moss-target: ~/.config/foot/foot.ini
[main]
font={{mono}}:size=11
pad=16x14

[cursor]
style=beam

[mouse]
hide-when-typing=yes

[colors]
alpha=0.94
background={{surface.hex}}
foreground={{on_surface.hex}}
regular0={{surface_container_highest.hex}}
regular1={{error.hex}}
regular2={{primary.hex}}
regular3={{tertiary.hex}}
regular4={{secondary.hex}}
regular5={{tertiary_container.hex}}
regular6={{primary_container.hex}}
regular7={{on_surface_variant.hex}}
bright0={{outline.hex}}
bright1={{error.hex}}
bright2={{primary.hex}}
bright3={{tertiary.hex}}
bright4={{secondary.hex}}
bright5={{tertiary.hex}}
bright6={{primary.hex}}
bright7={{on_surface.hex}}
T

cat > $TP/50-mako.conf <<'T'
#moss-target: ~/.config/mako/config
#moss-reload: makoctl reload
font={{font}} 11
background-color={{surface_container_high}}
text-color={{on_surface}}
border-color={{primary}}
progress-color=over {{primary_container}}
border-radius={{radius}}
border-size=0
padding=16
margin=14
width=380
anchor=top-right
default-timeout=6000
T

cat > $TP/60-swaylock.conf <<'T'
#moss-target: ~/.config/swaylock/config
color={{surface.hex}}
inside-color={{surface_container.hex}}
ring-color={{primary.hex}}
key-hl-color={{tertiary.hex}}
line-color=00000000
text-color={{on_surface.hex}}
indicator-radius=90
font={{font}}
T

cat > $TP/70-gtk-settings.ini <<'T'
#moss-target: ~/.config/gtk-3.0/settings.ini
#moss-target: ~/.config/gtk-4.0/settings.ini
#moss-reload: gsettings set org.gnome.desktop.interface color-scheme '{{scheme}}'; gsettings set org.gnome.desktop.interface icon-theme '{{icons}}'; gsettings set org.gnome.desktop.interface font-name '{{font}} 11'
[Settings]
gtk-theme-name=Adwaita
gtk-icon-theme-name={{icons}}
gtk-font-name={{font}} 11
gtk-application-prefer-dark-theme={{gtk_dark}}
T

cat > $TP/71-gtk3.css <<'T'
#moss-target: ~/.config/gtk-3.0/gtk.css
@define-color theme_bg_color {{surface}};
@define-color theme_fg_color {{on_surface}};
@define-color theme_base_color {{surface_container}};
@define-color theme_text_color {{on_surface}};
@define-color theme_selected_bg_color {{primary}};
@define-color theme_selected_fg_color {{on_primary}};
@define-color theme_unfocused_bg_color {{surface}};
@define-color theme_unfocused_fg_color {{on_surface_variant}};
@define-color theme_unfocused_base_color {{surface_container}};
@define-color theme_unfocused_text_color {{on_surface}};
@define-color theme_unfocused_selected_bg_color {{primary_container}};
@define-color theme_unfocused_selected_fg_color {{on_primary_container}};
@define-color insensitive_bg_color {{surface_container_low}};
@define-color insensitive_fg_color {{outline}};
@define-color borders {{outline_variant}};
@define-color unfocused_borders {{outline_variant}};
headerbar, .titlebar { background: {{surface_container}}; color: {{on_surface}}; box-shadow: none; }
button { border-radius: {{radius}}px; }
entry, menu, popover, .popover { border-radius: {{radius}}px; }
T

cat > $TP/72-gtk4.css <<'T'
#moss-target: ~/.config/gtk-4.0/gtk.css
@define-color accent_bg_color {{primary}};
@define-color accent_fg_color {{on_primary}};
@define-color accent_color {{primary}};
@define-color window_bg_color {{surface}};
@define-color window_fg_color {{on_surface}};
@define-color view_bg_color {{surface_container}};
@define-color view_fg_color {{on_surface}};
@define-color headerbar_bg_color {{surface_container}};
@define-color headerbar_fg_color {{on_surface}};
@define-color headerbar_border_color {{outline_variant}};
@define-color card_bg_color {{surface_container_high}};
@define-color card_fg_color {{on_surface}};
@define-color popover_bg_color {{surface_container_high}};
@define-color popover_fg_color {{on_surface}};
@define-color dialog_bg_color {{surface_container_high}};
@define-color dialog_fg_color {{on_surface}};
@define-color sidebar_bg_color {{surface_container_low}};
@define-color sidebar_fg_color {{on_surface}};
button { border-radius: {{radius}}px; }
T

# ---------------- helper commands ----------------
cat > $INC/usr/local/bin/moss-center <<'S'
#!/bin/bash
# Moss control center (wofi, Material 3 themed)
menu(){ wofi --dmenu --insensitive --width 440 --height "${2:-360}" -p "$1"; }
main=$(printf '%s\n' "Theme preset" "Custom color" "Dark / Light" "Corner radius" "Gaps" "Font" \
  "Edit Hyprland config" "Edit Waybar config" "Wi-Fi" "Bluetooth" "Sound" \
  "Install Moss Linux" "Lock" "Log out" "Reboot" "Power off" | menu Moss 520) || exit 0
case "$main" in
  "Theme preset")  p=$(moss-theme list | menu Preset 380) && moss-theme preset "$p" ;;
  "Custom color")  c=$(echo | menu "Hex color, e.g. #ff7043" 120) && moss-theme seed "$c" ;;
  "Dark / Light")  m=$(printf 'dark\nlight\n' | menu Mode 160) && moss-theme mode "$m" ;;
  "Corner radius") r=$(printf '0\n8\n12\n18\n24\n32\n' | menu Radius 300) && moss-theme radius "$r" ;;
  "Gaps")          g=$(printf '0\n4\n8\n12\n16\n24\n' | menu Gaps 300) && moss-theme gaps "$g" ;;
  "Font")          f=$(fc-list : family | sed 's/,.*//' | sort -u | menu Font 500) && moss-theme font "$f" ;;
  "Edit Hyprland config") foot -e nano ~/.config/hypr/hyprland.conf ;;
  "Edit Waybar config")   foot -e nano ~/.config/waybar/config ;;
  "Wi-Fi")      nm-connection-editor ;;
  "Bluetooth")  blueman-manager ;;
  "Sound")      pavucontrol ;;
  "Install Moss Linux") moss-install ;;
  "Lock")       swaylock -f ;;
  "Log out")    hyprctl dispatch exit ;;
  "Reboot")     systemctl reboot ;;
  "Power off")  systemctl poweroff ;;
esac
S
cat > $INC/usr/local/bin/moss-install <<'S'
#!/bin/sh
exec sudo -E env XDG_RUNTIME_DIR="/run/user/$(id -u)" WAYLAND_DISPLAY="$WAYLAND_DISPLAY" QT_QPA_PLATFORM=wayland calamares
S
cat > $INC/usr/local/bin/moss-shot <<'S'
#!/bin/sh
mkdir -p ~/Pictures
f=~/Pictures/shot-$(date +%Y%m%d-%H%M%S).png
grim -g "$(slurp)" - | tee "$f" | wl-copy
S

# ---------------- chroot hook ----------------
cat > config/hooks/live/0100-moss.hook.chroot <<'HOOK'
#!/bin/sh
set -e
chmod +x /usr/local/bin/moss-* /usr/local/sbin/moss-getty
rm -f /etc/os-release
cat > /etc/os-release <<'OSR'
PRETTY_NAME="Moss Linux"
NAME="Moss Linux"
VERSION="1.0 (Fern)"
VERSION_ID="1.0"
ID=moss
ID_LIKE=debian
OSR
echo "Moss Linux \\n \\l" > /etc/issue
echo "moss" > /etc/hostname
systemctl enable NetworkManager bluetooth 2>/dev/null || true
systemctl set-default multi-user.target
gtk-update-icon-cache -f /usr/share/icons/hicolor 2>/dev/null || true
fc-cache -f 2>/dev/null || true
HOME=/etc/skel MOSS_NO_RELOAD=1 /usr/local/bin/moss-theme apply
HOOK
chmod +x config/hooks/live/0100-moss.hook.chroot $INC/usr/local/bin/moss-* $INC/usr/local/sbin/moss-getty

# ---------------- build ----------------
lb build 2>&1 | tee build.log
ISO=$(ls -1 *.iso | head -n1)
cp "$ISO" "$OUT/moss-linux.iso"
echo "DONE -> $OUT/moss-linux.iso"
