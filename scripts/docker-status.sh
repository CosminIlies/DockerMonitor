#!/usr/bin/env bash
# docker-status.sh - Waybar custom module for Docker container status
# Outputs JSON for waybar with compose project summary

set -uo pipefail

# Icons
ICON_RUNNING="󰀦"
ICON_STOPPED="󰝤"
ICON_NONE=""

# Get compose project name
get_compose_project() {
    docker inspect --format '{{index .Config.Labels "com.docker.compose.project"}}' "$1" 2>/dev/null
}

# Get running container count
running_count=$(docker ps --format '{{.Names}}' 2>/dev/null | wc -l)
all_count=$(docker ps -a --format '{{.Names}}' 2>/dev/null | wc -l)

# Build output
if [[ "$running_count" -gt 0 ]]; then
    # Build tooltip grouped by compose project
    tmpfile=$(mktemp)
    docker ps --format '{{.Names}}' 2>/dev/null > "$tmpfile"
    
    declare -A projects
    standalone=""
    
    while IFS= read -r name; do
        [[ -z "$name" ]] && continue
        
        project=$(get_compose_project "$name")
        
        if [[ -n "$project" ]]; then
            if [[ -z "${projects[$project]:-}" ]]; then
                projects[$project]="$name"
            else
                projects[$project]="${projects[$project]}
$name"
            fi
        else
            standalone="${standalone}${name}\n  "
        fi
    done < "$tmpfile"
    
    rm -f "$tmpfile"
    
    # Build tooltip
    tooltip=""
    
    for project in $(echo "${!projects[@]}" | tr ' ' '\n' | sort); do
        count=$(echo "${projects[$project]}" | wc -l)
        tooltip="${tooltip}📦 ${project} (${count} running)\n"
    done
    
    if [[ -n "$standalone" ]]; then
        tooltip="${tooltip}⬡ Standalone containers:\n  ${standalone}"
    fi
    
    # Escape tooltip for JSON
    tooltip=$(echo -e "$tooltip" | head -c -1 | sed 's/"/\\"/g' | tr '\n' '\\n')
    
    echo "{\"text\": \"${ICON_RUNNING} ${running_count}\", \"class\": \"running\", \"tooltip\": \"${tooltip}\"}"
elif [[ "$all_count" -gt 0 ]]; then
    echo "{\"text\": \"${ICON_STOPPED} 0\", \"class\": \"stopped\", \"tooltip\": \"No running containers (${all_count} total)\"}"
else
    echo "{\"text\": \"${ICON_NONE}\", \"class\": \"empty\", \"tooltip\": \"No containers\"}"
fi
