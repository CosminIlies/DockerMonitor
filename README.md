# Docker Watcher for Waybar

A lightweight Docker container monitor that integrates with Waybar via Rofi menus.

## Features

- Shows running container count in the waybar
- Groups containers by Docker Compose project
- Tooltip shows compose projects with running counts
- Click to open menu with all containers grouped by project
- **Compose project actions**: Start/Stop/Restart all containers in a project
- **Container actions**: Start/Stop/Restart individual containers, view logs, exec shell

## Dependencies

- **docker** - Container runtime
- **waybar** - Status bar for Wayland
- **rofi** or **wofi** - Menu application (with wayland support)
- **foot** or any terminal emulator (configurable)

### Arch Linux Install

```bash
pacman -S docker waybar rofi foot
sudo systemctl enable --now docker
sudo usermod -aG docker $USER
```

**Note:** Log out and back in for docker group membership to take effect.

## Installation

1. Copy scripts to waybar config:
```bash
mkdir -p ~/.config/waybar/scripts
cp scripts/* ~/.config/waybar/scripts/
chmod +x ~/.config/waybar/scripts/*.sh
```

2. Copy CSS styles to waybar config:
```bash
mkdir -p ~/.config/waybar/styles
cp config/docker.css ~/.config/waybar/styles/
```

3. Add to your waybar config (`~/.config/waybar/config` or `~/.config/waybar/config.jsonc`):

Include the stylesheet in your main style.css or add the docker-specific styles:
```css
/* In your style.css, add: */
@import "styles/docker.css";
```

Add the module to your modules:
```jsonc
"modules-left": ["...other modules...", "custom/docker"],
```

Or anywhere you prefer:
```jsonc
// Add this module configuration
"custom/docker": {
    "exec": "~/.config/waybar/scripts/docker-status.sh",
    "return-type": "json",
    "interval": 5,
    "on-click": "~/.config/waybar/scripts/docker-menu.sh",
    "tooltip": true
}
```

4. Restart waybar:
```bash
# For sway
swaymsg restart

# For hyprland
hyprctl reload
```

## Configuration

### Terminal Emulator

The scripts use `foot` by default. To use a different terminal, set the `TERMINAL` environment variable in each script:

```bash
# In docker-menu.sh, docker-container-actions.sh, docker-compose-actions.sh
TERMINAL="kitty"  # or alacritty, xterm, etc.
```

### Docker Socket Permission

If you get permission errors, ensure your user is in the docker group:
```bash
sudo usermod -aG docker $USER
newgrp docker
```

## Usage

### Waybar Icon
- **Icon**: Shows `󰀦 N` where N is the count of running containers
- **Hover**: Tooltip shows compose projects with running counts
- **Click**: Opens Rofi menu with containers grouped by project

### Menu Structure
```
📦 site_nunta_tudor (3/3)     ← Compose project (click for project actions)
  ▶ backend | image | Up...    ← Individual containers (click for container actions)
  ▶ frontend | image | Up...
  ▶ postgres | image | Up...
📦 todo_app (3/4)
  ▶ app | image | Up...
  ■ db | image | Exited...
⬡ Standalone                    ← Containers not part of compose
  ■ my_container | image | Exited
```

### Project Actions (when selecting 📦 project)
- **Start All** - Start all containers in the project
- **Stop All** - Stop all containers in the project
- **Restart All** - Restart all containers in the project
- **View Logs** - Open terminal with compose logs
- **List Containers** - Show notification with container names

### Container Actions (when selecting individual container)
- **Start** / **Stop** / **Restart**
- **Logs** - View last 100 lines
- **Follow Logs** - Stream logs in real-time
- **Exec Shell** - Open shell in container

## Icons

| Icon | Meaning |
|------|---------|
| 📦 | Docker Compose project |
| ▶ | Running container |
| ■ | Stopped/Exited container |
| ⏸ | Paused container |
| ↻ | Restarting container |
| ⬡ | Standalone container (not in compose) |

## File Structure

```
~/.config/waybar/
├── scripts/
│   ├── docker-status.sh           # Waybar module script
│   ├── docker-menu.sh            # Main menu launcher
│   ├── docker-list.sh            # Container listing (grouped)
│   ├── docker-compose-actions.sh  # Compose project actions
│   └── docker-container-actions.sh # Container actions
├── styles/
│   └── docker.css                # CSS styles
└── config (your waybar config)
```

## Troubleshooting

### Module shows empty or no icon
- Check Docker is running: `docker ps`
- Check script permissions: `ls -la ~/.config/waybar/scripts/`
- Test script manually: `~/.config/waybar/scripts/docker-status.sh`

### Click doesn't open menu
- Ensure rofi or wofi is installed and in PATH
- Check waybar logs: `tail -f ~/.cache/waybar/waybar.log`

### Compose project not detected
- Ensure containers were started with `docker compose up`
- Check labels: `docker inspect <container> | grep compose.project`

### Permission denied errors
- Add user to docker group: `sudo usermod -aG docker $USER`
- Log out and back in, or run `newgrp docker`

## License

MIT
