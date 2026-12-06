#!/usr/bin/env zsh

NOTES_DIR="${1:-$HOME/school/notes}"

if [ -z "$ROFI_RETV" ] || [ "$ROFI_RETV" -eq 0 ]; then
    # find emits readdir order, which is filesystem-dependent and so differs
    # between machines; rofi will not fix it either (config.rasi sets sort: false).
    # -V keeps 2. ahead of 10.; LC_ALL=C keeps the order off the machine's locale.
    find "$NOTES_DIR" -type f -name "*.pdf" ! -path "*/aux/*" | sed "s|$NOTES_DIR/||" | \
        LC_ALL=C sort -V | \
        awk '{
            full = $0
            gsub(/[0-9]+\.[^/]+\//, "")
            printf "%s\x00display\x1f%d. %s\n", full, NR, $0
        }'
    exit 0
fi

if [ "$ROFI_RETV" -eq 1 ]; then
    if [ -f "$NOTES_DIR/$2" ]; then
        full_path="$NOTES_DIR/$2"
    else
        parent=$(dirname "$2")
        filename=$(basename "$2")
        full_path=$(find "$NOTES_DIR/$parent" -maxdepth 2 -name "$filename" -type f 2>/dev/null | head -1)
    fi
    if [[ "$2" == */books/* ]]; then
        zathura "$full_path" >/dev/null 2>&1 &
    else
        zathura --config-dir ~/.config/catzat "$full_path" >/dev/null 2>&1 &
    fi
    exit 0
fi
