#!/usr/bin/env bash

# Directory containing your animated files
WALLPAPER_DIR="$HOME/Pictures/gifs"

# Time between changes (5 minutes)
INTERVAL=100

SOCKET="/tmp/mpv-wallpaper.sock"

cleanup() {
    [ -n "$current_pid" ] && kill "$current_pid" 2>/dev/null
    rm -f "$SOCKET"
}

trap cleanup EXIT INT TERM

# Find all GIF and WebP files
mapfile -d '' files < <(
    find "$WALLPAPER_DIR" -type f \
        \( -iname "*.gif" -o -iname "*.webp" \) -print0
)

if [ ${#files[@]} -eq 0 ]; then
    echo "No GIF or WebP files found in $WALLPAPER_DIR"
    exit 1
fi

current_pid=""
last=-1

rm -f "$SOCKET"

while true; do
    while :; do
        index=$((RANDOM % ${#files[@]}))
        (( ${#files[@]} == 1 || index != last )) && break
    done
    last=$index
    file="${files[$index]}"

    echo "Playing: $file"

    if [ ! -S "$SOCKET" ]; then
    mpv \
        --fullscreen \
        --loop-file=inf \
        --no-audio \
        --input-ipc-server="$SOCKET" \
        "$file" &
    current_pid=$!

    # Give mpv time to create the socket
    sleep 1
else
    echo '{ "command": ["loadfile", "'"$file"'", "replace"] }' \
        | socat - "$SOCKET"
fi
    sleep "$INTERVAL"
done
