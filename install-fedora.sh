#!/usr/bin/env bash
set -euo pipefail

echo "=== Installing Abhi Terminal Music Player (Fedora) ==="

# 1. Install system dependencies
sudo dnf install -y nano tmux cava mpv socat jq fzf python3 python3-pip curl unzip libnotify

# Enable RPM Fusion Free and switch from ffmpeg-free to full ffmpeg if needed
if ! rpm -q rpmfusion-free-release >/dev/null 2>&1; then
    sudo dnf install -y "https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-$(rpm -E %fedora).noarch.rpm"
fi
if rpm -q ffmpeg-free >/dev/null 2>&1; then
    sudo dnf swap -y ffmpeg-free ffmpeg --allowerasing
else
    sudo dnf install -y ffmpeg --allowerasing
fi

# 2. Install Deno (required by yt-dlp for YouTube JS challenges)
if ! command -v deno >/dev/null 2>&1 && [[ ! -x "$HOME/.deno/bin/deno" ]]; then
  curl -fsSL https://deno.land/install.sh | sh -s -- -y
fi
[[ -x "$HOME/.deno/bin/deno" ]] && sudo ln -sfn "$HOME/.deno/bin/deno" /usr/local/bin/deno

# 3. Create directories and Python virtual environments
mkdir -p "$HOME/.local/bin" "$HOME/.local/share/music-player/playlists" "$HOME/.config/music-player" "$HOME/.local/share/music-player/playlists" "$HOME/.local/share/music-player/youtube-exports" "$HOME/.config/music-player" "$HOME/Music" "$HOME/Videos"

python3 -m venv "$HOME/.local/share/music-player/yt-dlp-venv"
"$HOME/.local/share/music-player/yt-dlp-venv/bin/pip" install -U pip "yt-dlp[default]"

python3 -m venv "$HOME/.local/share/music-player/radio-venv"
"$HOME/.local/share/music-player/radio-venv/bin/pip" install -U pip ytmusicapi

python3 -m venv "$HOME/.local/share/music-player/youtube-venv"
"$HOME/.local/share/music-player/youtube-venv/bin/pip" install -U pip google-api-python-client google-auth-oauthlib google-auth-httplib2

# 4. Copy scripts from this repo and make them executable
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cp -f "$SCRIPT_DIR"/bin/* "$HOME/.local/bin/"
chmod +x "$HOME/.local/bin/"*
cp -f "$SCRIPT_DIR"/share/stop-on-error.lua "$HOME/.local/share/music-player/"

# 5. Create global symlinks
sudo ln -sfn "$HOME/.local/bin/music" /usr/local/bin/music
[[ -f "$HOME/.local/bin/ytv" ]] && sudo ln -sfn "$HOME/.local/bin/ytv" /usr/local/bin/ytv
[[ -f "$HOME/.local/bin/music-export" ]] && sudo ln -sfn "$HOME/.local/bin/music-export" /usr/local/bin/music-export

echo "=== INSTALLATION COMPLETE! Run: music ==="

# Configure cava with 60 FPS, noncurses, and 8-stop green-to-red gradient
mkdir -p "$HOME/.config/cava" "$HOME/.local/share/music-player/playlists" "$HOME/.local/share/music-player/youtube-exports" "$HOME/.config/music-player" "$HOME/Music" "$HOME/Videos"
cat <<'CAVA_EOF' > "$HOME/.config/cava/config"
[general]
framerate = 60
autosens = 1
overshoot = 10
sensitivity = 70
bars = 0
bar_width = 2
bar_spacing = 1

[input]
method = pulse
source = auto

[output]
method = noncurses

[color]
gradient = 1
gradient_count = 8
gradient_color_1 = '#59cc33'
gradient_color_2 = '#80cc33'
gradient_color_3 = '#a6cc33'
gradient_color_4 = '#cccc33'
gradient_color_5 = '#cca633'
gradient_color_6 = '#cc8033'
gradient_color_7 = '#cc5933'
gradient_color_8 = '#cc3333'
CAVA_EOF

# Enable clickable panes and TrueColor passthrough in tmux
touch "$HOME/.tmux.conf"
grep -q 'set -g mouse on' "$HOME/.tmux.conf" || \
    echo 'set -g mouse on' >> "$HOME/.tmux.conf"
grep -q 'default-terminal "tmux-256color"' "$HOME/.tmux.conf" || \
    echo 'set -g default-terminal "tmux-256color"' >> "$HOME/.tmux.conf"
grep -q 'terminal-overrides ",xterm-256color:Tc"' "$HOME/.tmux.conf" || \
    echo 'set -ga terminal-overrides ",xterm-256color:Tc"' >> "$HOME/.tmux.conf"
