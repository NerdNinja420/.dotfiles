#!/usr/bin/env zsh

COMMITS=(
    # ── Code changes ─────────────────────────────────────────────
    "1.  ✨ feat     — add new functionality"
    "2.  🩹 fix      — quick fix or correction"
    "3.  🐛 bug      — fix discovered bug"
    "4.  🚀 perf     — improve performance"
    "5.  ♻️ refactor — restructure code"
    "6.  🎨 style    — formatting, whitespace changes"
    # ── Config / environment ──────────────────────────────────────
    "7.  ⚙️ conf     — change configuration"
    "8.  🛠️ env      — development environment"
    "9.  📦 deps     — update dependencies"
    # ── Workflow / progress ───────────────────────────────────────
    "10. 🎯 wip      — work in progress"
    "11. 🟢 solve    — complete exercise or problem"
    "12. 🚚 move     — move or rename code"
    "13. 🔀 merge    — merge branches"
    "14. 📝 revert   — revert changes"
    "15. 💣 breaking — introduce breaking changes"
    # ── Quality / safety ─────────────────────────────────────────
    "16. 🧪 test     — add or update tests"
    "17. 🔒 security — fix security issues"
    "18. 🔧 chore    — maintenance tasks"
    "19. 📚 docs     — update documentation"
    # ── Notes ────────────────────────────────────────────────────
    "20. 💬 note     — add new note or annotation"
    "21. ✏️ edit     — edit or update existing note"
    "22. 🗑️ remove   — delete or drop a note"
    "23. 🔖 tag      — tag or label a note"
    "24. 📌 pin      — pin or bookmark a note"
    "25. 🗂️ organise — reorganise or sort notes"
    "26. 🔗 link     — link notes together"
    "27. 🗃️ archive  — archive a note"
    "28. ✅ todo     — add or resolve a TODO marker"
    "29. 💡 idea     — capture idea or rough thought"
    "30. 📤 export   — export notes"
    "31. 📥 import   — import notes"
)

if [ -z "$ROFI_RETV" ] || [ "$ROFI_RETV" -eq 0 ]; then
    printf '%s\n' "${COMMITS[@]}"
    exit 0
fi

if [ "$ROFI_RETV" -eq 1 ]; then
    echo "$1" | sed 's/^[0-9]*\. *//' | awk '{printf "%s %s(", $1, $2}' | tr -d '\n' | wl-copy
fi
