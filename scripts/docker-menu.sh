#!/usr/bin/env bash
# docker-menu.sh - Main Docker menu launcher for waybar
# Opens rofi/dmenu showing containers grouped by compose project

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"

# Use rofi or wofi (auto-detect)
if command -v rofi &>/dev/null; then
    MENU="rofi"
elif command -v wofi &>/dev/null; then
    MENU="wofi"
else
    notify-send "Docker Watcher" "Neither rofi nor wofi found"
    exit 1
fi

# Terminal emulator (customize this)
TERMINAL="${TERMINAL:-foot}"

# Check if docker is available
if ! command -v docker &>/dev/null; then
    notify-send "Docker Watcher" "Docker is not installed or not in PATH"
    exit 1
fi

# Get container list
container_list=$(bash "${SCRIPT_DIR}/docker-list.sh")

if [[ -z "$container_list" ]]; then
    notify-send "Docker Watcher" "No containers found"
    exit 0
fi

# Run the container list script and pipe to menu
case "$MENU" in
    rofi)
        selected=$(echo "$container_list" | rofi -dmenu -i -p "Docker:")
        ;;
    wofi)
        selected=$(echo "$container_list" | wofi --dmenu --prompt "Docker:")
        ;;
esac

# Exit if nothing selected
if [[ -z "$selected" ]]; then
    exit 0
fi

# Check if selected a compose group (📦) or a container
if [[ "$selected" == 📦* ]]; then
    # Extract project name
    project=$(echo "$selected" | sed 's/^📦 //' | awk '{print $1}' | xargs)
    
    # Run compose action menu
    bash "${SCRIPT_DIR}/docker-compose-actions.sh" "$project"
else
    # Extract container name: remove leading whitespace, then remove icon and everything after |
    container=$(echo "$selected" | sed 's/^[[:space:]]*//' | sed 's/^[▶■⏸↻][[:space:]]*//' | awk -F'|' '{print $1}' | xargs)
    
    # Verify container exists
    if ! docker ps -a --format '{{.Names}}' | grep -qx "$container"; then
        notify-send "Docker Watcher" "Container not found: $container"
        exit 1
    fi
    
    # Run action menu
    bash "${SCRIPT_DIR}/docker-container-actions.sh" "$container"
fi
