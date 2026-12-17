#!/usr/bin/env bash

WALL_DIR="$HOME/Pictures/Wallpapers"
ROFI_THEME="$HOME/.config/rofi/themes/wallpaper.rasi"
CACHE_FILE="$HOME/.cache/rofi-wallpaper-history"
CURRENT_LINK="$HOME/.cache/current_wallpaper"

mkdir -p "$HOME/.cache"
touch "$CACHE_FILE"

CURRENT_WALL=$(readlink "$CURRENT_LINK" 2>/dev/null || true)

# One rofi row: name plus thumbnail
entry() {
    printf '%s\0icon\x1f%s\n' "${1#"$WALL_DIR"/}" "$1"
}

# Most used first, then the rest
menu() {
    while IFS= read -r img; do
        [[ -f "$img" && "$img" == "$WALL_DIR"/* ]] && entry "$img"
    done < <(sort "$CACHE_FILE" | uniq -c | sort -nr | sed -E 's/^ *[0-9]+ //')

    find -L "$WALL_DIR" -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) | sort |
        while IFS= read -r img; do
            grep -qxF -- "$img" "$CACHE_FILE" || entry "$img"
        done
}

MENU_FILE=$(mktemp)
trap 'rm -f "$MENU_FILE"' EXIT
menu > "$MENU_FILE"

# Highlight the current wallpaper
mapfile -t ITEMS < <(cut -d '' -f1 < "$MENU_FILE")
SELECTED_ROW=0
for idx in "${!ITEMS[@]}"; do
    if [[ "$WALL_DIR/${ITEMS[$idx]}" == "$CURRENT_WALL" ]]; then
        SELECTED_ROW=$idx
        break
    fi
done

SELECTED=$(rofi -dmenu -i -show-icons -theme "$ROFI_THEME" \
    -selected-row "$SELECTED_ROW" -p "" < "$MENU_FILE")

if [[ -n "$SELECTED" ]]; then
    FULL_PATH="$WALL_DIR/$SELECTED"
    echo "$FULL_PATH" >> "$CACHE_FILE"
    ln -sfn "$FULL_PATH" "$CURRENT_LINK"
    noctalia msg wallpaper-set "$FULL_PATH"
fi
