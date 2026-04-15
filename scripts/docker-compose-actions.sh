#!/usr/bin/env bash
# docker-compose-actions.sh - Docker Compose project actions
# Usage: docker-compose-actions.sh <project_name>

set -euo pipefail

PROJECT="${1:-}"

if [[ -z "$PROJECT" ]]; then
    echo "Usage: $0 <project_name>"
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

# Find compose working directory for project
get_compose_dir() {
    local project="$1"
    local container
    container=$(docker ps -a --filter "label=com.docker.compose.project=$project" --format '{{.Names}}' | head -1)
    
    if [[ -n "$container" ]]; then
        docker inspect --format '{{index .Config.Labels "com.docker.compose.project.working_dir"}}' "$container" 2>/dev/null
    fi
}

# Count running containers in project
count_running() {
    docker ps --filter "label=com.docker.compose.project=$PROJECT" --format '{{.Names}}' 2>/dev/null | wc -l
}

# Count total containers in project
count_total() {
    docker ps -a --filter "label=com.docker.compose.project=$PROJECT" --format '{{.Names}}' 2>/dev/null | wc -l
}

# Check if any container in project is running
is_running() {
    [[ $(count_running) -gt 0 ]]
}

# Show action menu
show_menu() {
    local running
    running=$(count_running)
    local total
    total=$(count_total)
    
    local actions=()
    
    if is_running; then
        actions=("Stop All" "Restart All" "View Logs" "List Containers")
    else
        actions=("Start All" "Restart All" "View Logs" "List Containers")
    fi
    
    printf '%s\n' "${actions[@]}"
}

# Get container list for project
get_containers() {
    docker ps -a --filter "label=com.docker.compose.project=$PROJECT" --format '{{.Names}}' 2>/dev/null | sort
}

# Execute action
do_action() {
    local action="$1"
    local compose_dir
    compose_dir=$(get_compose_dir "$PROJECT")
    
    case "$action" in
        "Start All")
            if [[ -n "$compose_dir" && -f "$compose_dir/docker-compose.yml" ]]; then
                (cd "$compose_dir" && docker compose start)
                notify-send "Docker" "Started: $PROJECT"
            else
                # Fallback: start all containers individually
                get_containers | xargs docker start
                notify-send "Docker" "Started: $PROJECT (manual)"
            fi
            ;;
        "Stop All")
            if [[ -n "$compose_dir" && -f "$compose_dir/docker-compose.yml" ]]; then
                (cd "$compose_dir" && docker compose stop)
                notify-send "Docker" "Stopped: $PROJECT"
            else
                get_containers | xargs docker stop
                notify-send "Docker" "Stopped: $PROJECT (manual)"
            fi
            ;;
        "Restart All")
            if [[ -n "$compose_dir" && -f "$compose_dir/docker-compose.yml" ]]; then
                (cd "$compose_dir" && docker compose restart)
                notify-send "Docker" "Restarted: $PROJECT"
            else
                get_containers | xargs docker restart
                notify-send "Docker" "Restarted: $PROJECT (manual)"
            fi
            ;;
        "View Logs")
            if [[ -n "$compose_dir" && -f "$compose_dir/docker-compose.yml" ]]; then
                $TERMINAL -e "cd $compose_dir && docker compose logs --tail 100" &
            else
                local first_container
                first_container=$(get_containers | head -1)
                $TERMINAL -e docker logs --tail 100 "$first_container" &
            fi
            ;;
        "List Containers")
            local containers
            containers=$(get_containers | tr '\n' ' ')
            notify-send "Docker" "$PROJECT containers: $containers"
            ;;
    esac
}

# Main
action_list=$(show_menu)
if [[ -z "$action_list" ]]; then
    notify-send "Docker Watcher" "No actions available for $PROJECT"
    exit 1
fi

case "$MENU" in
    rofi)
        selected=$(echo "$action_list" | rofi -dmenu -i -p "Compose: $PROJECT")
        ;;
    wofi)
        selected=$(echo "$action_list" | wofi --dmenu --prompt "Compose: $PROJECT")
        ;;
esac

if [[ -n "$selected" ]]; then
    do_action "$selected"
fi
