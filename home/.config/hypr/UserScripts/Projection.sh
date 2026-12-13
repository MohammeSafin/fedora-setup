#!/bin/bash
# Windows+P style projection menu (SUPER P)
# Usage: Projection.sh [pc|duplicate|extend|second|cast]  (no argument = rofi menu)

laptop="eDP-1"

# Every connected screen except the laptop panel, including disabled ones
externals() {
    hyprctl -j monitors all | jq -r --arg l "$laptop" '.[].name | select(. != $l)'
}

menu() {
    cat <<EOF
󰍹  PC screen only
󰍺  Duplicate
󰹑  Extend
󰶐  Second screen only
󰄘  Cast to TV (wireless)
EOF
}

mode="$1"
if [ -z "$mode" ]; then
    choice=$(menu | rofi -dmenu -i -p "Project")
    case "$choice" in
        *"PC screen only"*) mode=pc ;;
        *Duplicate*)        mode=duplicate ;;
        *Extend*)           mode=extend ;;
        *"Second screen"*)  mode=second ;;
        *Cast*)             mode=cast ;;
        *) exit 0 ;;
    esac
fi

# Waybar only picks up an external screen when it appears as a new output,
# so turn each one off before giving it its new mode
replug() {
    for m in $ext; do hyprctl keyword monitor "$m,disable"; done
    sleep 1
}

# swww forgets the image on outputs that were off; put the current one back
wallpaper() {
    sleep 1
    swww img "$(readlink -f "$HOME/.config/rofi/.current_wallpaper")" --transition-type none
}

ext=$(externals)
if [ -z "$ext" ] && [ "$mode" != pc ] && [ "$mode" != cast ]; then
    notify-send -u low "Projection" "No external display connected"
    exit 1
fi

case "$mode" in
    pc)
        hyprctl keyword monitor "$laptop,preferred,0x0,1"
        for m in $ext; do hyprctl keyword monitor "$m,disable"; done
        ;;
    duplicate)
        hyprctl keyword monitor "$laptop,preferred,0x0,1"
        replug
        for m in $ext; do hyprctl keyword monitor "$m,preferred,auto,1,mirror,$laptop"; done
        ;;
    extend)
        hyprctl keyword monitor "$laptop,preferred,0x0,1"
        replug
        for m in $ext; do hyprctl keyword monitor "$m,preferred,auto-right,1"; done
        ;;
    second)
        # The laptop stays on until the externals are back, so there is never a moment with no screen
        hyprctl keyword monitor "$laptop,preferred,0x0,1"
        replug
        for m in $ext; do hyprctl keyword monitor "$m,preferred,auto,1"; done
        sleep 1
        hyprctl keyword monitor "$laptop,disable"
        ;;
    cast)
        pgrep -x gnome-network-d > /dev/null || gnome-network-displays &
        exit 0
        ;;
    *)
        echo "Usage: $0 [pc|duplicate|extend|second|cast]" >&2
        exit 1
        ;;
esac

wallpaper
notify-send -u low "Projection" "Mode: $mode"
