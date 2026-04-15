#!/usr/bin/env bash
# docker-list.sh - List all Docker containers for rofi
# Outputs grouped by compose project, with individual containers nested

set -uo pipefail

# Icons
ICON_PROJECT="📦"
ICON_RUNNING="▶"
ICON_STOPPED="■"
ICON_PAUSED="⏸"
ICON_RESTARTING="↻"
ICON_STANDALONE="⬡"

# Normalize status from docker ps
normalize_status() {
    local status="$1"
    case "$status" in
        Up*)        echo "running" ;;
        Exited*)    echo "exited" ;;
        Paused)     echo "paused" ;;
        Restarting) echo "restarting" ;;
        *)          echo "$status" ;;
    esac
}

# Get icon for status
get_status_icon() {
    case "$1" in
        running)    echo "$ICON_RUNNING" ;;
        exited)     echo "$ICON_STOPPED" ;;
        paused)     echo "$ICON_PAUSED" ;;
        restarting) echo "$ICON_RESTARTING" ;;
        *)          echo "$ICON_STOPPED" ;;
    esac
}

# Check if docker is available
if ! command -v docker &>/dev/null; then
    exit 1
fi

# Get compose project name for a container
get_compose_project() {
    docker inspect --format '{{index .Config.Labels "com.docker.compose.project"}}' "$1" 2>/dev/null
}

# Check if container is part of a compose group
is_compose_container() {
    local project
    project=$(get_compose_project "$1")
    [[ -n "$project" ]]
}

# Main: process containers and group by project
output=""

# Create temp files for grouping
tmpfile=$(mktemp)
composetmp=$(mktemp)
standalonetmp=$(mktemp)

# Get all containers
docker ps -a --format '{{.Names}}|{{.Image}}|{{.Status}}' 2>/dev/null > "$tmpfile"

while IFS='|' read -r name image status; do
    [[ -z "$name" ]] && continue
    
    project=$(get_compose_project "$name")
    norm_status=$(normalize_status "$status")
    icon=$(get_status_icon "$norm_status")
    
    if [[ -n "$project" ]]; then
        echo "${icon} ${name} | ${image} | ${status}" >> "$composetmp"
    else
        echo "${icon} ${name} | ${image} | ${status}" >> "$standalonetmp"
    fi
done < "$tmpfile"

# Output compose groups (grouped by project)
if [[ -s "$composetmp" ]]; then
    # Get unique projects and their container counts
    while IFS= read -r project; do
        [[ -z "$project" ]] && continue
        
        running_count=$(docker ps --filter "label=com.docker.compose.project=$project" --format '{{.Names}}' 2>/dev/null | wc -l)
        total_count=$(docker ps -a --filter "label=com.docker.compose.project=$project" --format '{{.Names}}' 2>/dev/null | wc -l)
        
        echo "${ICON_PROJECT} ${project} (${running_count}/${total_count})"
        
        # Get containers for this project
        docker ps -a --filter "label=com.docker.compose.project=$project" --format '{{.Names}}|{{.Image}}|{{.Status}}' 2>/dev/null | sort | while IFS='|' read -r cname cimage cstatus; do
            [[ -z "$cname" ]] && continue
            cnorm=$(normalize_status "$cstatus")
            cicon=$(get_status_icon "$cnorm")
            echo "  ${cicon} ${cname} | ${cimage} | ${cstatus}"
        done
    done < <(docker ps -a --format '{{.Names}}' 2>/dev/null | while read name; do get_compose_project "$name"; done | sort -u)
fi

# Output standalone containers
if [[ -s "$standalonetmp" ]]; then
    echo "${ICON_STANDALONE} Standalone"
    sort "$standalonetmp" | sed 's/^/  /'
fi

# Cleanup
rm -f "$tmpfile" "$composetmp" "$standalonetmp"
