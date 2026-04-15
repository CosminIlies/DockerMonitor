#!/usr/bin/env bash
# docker-container-actions.sh - Container action menu
# Usage: docker-container-actions.sh <container_name>

set -euo pipefail

CONTAINER="${1:-}"

if [[ -z "$CONTAINER" ]]; then
    echo "Usage: $0 <container_name>"
    exit 1
fi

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

# Get current container status (running, exited, paused, etc.)
get_status() {
    docker inspect --format '{{.State.Status}}' "$CONTAINER" 2>/dev/null || echo "unknown"
}

# Show action menu
show_menu() {
    local status
    status=$(get_status)
    
    local actions=()
    
    case "$status" in
        running)
            actions=("Stop" "Restart" "Logs" "Follow Logs" "Exec Shell")
            ;;
        exited)
            actions=("Start" "Restart" "Logs" "Remove")
            ;;
        paused)
            actions=("Unpause" "Restart" "Logs" "Exec Shell")
            ;;
        *)
            actions=("Start" "Logs" "Remove")
            ;;
    esac
    
    printf '%s\n' "${actions[@]}"
}

# Execute action
do_action() {
    local action="$1"
    
    case "$action" in
        "Start")
            docker start "$CONTAINER" && notify-send "Docker" "Started: $CONTAINER"
            ;;
        "Stop")
            docker stop "$CONTAINER" && notify-send "Docker" "Stopped: $CONTAINER"
            ;;
        "Restart")
            docker restart "$CONTAINER" && notify-send "Docker" "Restarted: $CONTAINER"
            ;;
        "Pause")
            docker pause "$CONTAINER" && notify-send "Docker" "Paused: $CONTAINER"
            ;;
        "Unpause")
            docker unpause "$CONTAINER" && notify-send "Docker" "Unpaused: $CONTAINER"
            ;;
        "Logs")
            $TERMINAL -e docker logs --tail 100 "$CONTAINER" &
            ;;
        "Follow Logs")
            $TERMINAL -e docker logs -f "$CONTAINER" &
            ;;
        "Exec Shell")
            $TERMINAL -e docker exec -it "$CONTAINER" /bin/sh &
            ;;
        "Remove")
            case "$MENU" in
                rofi)
                    confirm=$(echo -e "Yes\nNo" | rofi -dmenu -i -p "Remove $CONTAINER?")
                    ;;
                wofi)
                    confirm=$(echo -e "Yes\nNo" | wofi --dmenu --prompt "Remove $CONTAINER?")
                    ;;
            esac
            if [[ "$confirm" == "Yes" ]]; then
                docker rm -f "$CONTAINER" && notify-send "Docker" "Removed: $CONTAINER"
            fi
            ;;
        *)
            echo "Unknown action: $action"
            ;;
    esac
}

# Main
action_list=$(show_menu)
if [[ -z "$action_list" ]]; then
    notify-send "Docker Watcher" "No actions available"
    exit 1
fi

case "$MENU" in
    rofi)
        selected=$(echo "$action_list" | rofi -dmenu -i -p "Actions for $CONTAINER:")
        ;;
    wofi)
        selected=$(echo "$action_list" | wofi --dmenu --prompt "Actions for $CONTAINER:")
        ;;
esac

if [[ -n "$selected" ]]; then
    do_action "$selected"
fi
