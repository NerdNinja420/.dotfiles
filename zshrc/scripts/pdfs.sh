#!/usr/bin/env zsh

# ─── Strict Mode ─────────────────────────────────────────────────────────
set -e
set -o pipefail

# ─── Import logging ────────────────────────────────
source ~/.config/zshrc/scripts/logging.sh

on_exit() {
  local exit_code=$?
  if [[ $exit_code -ne 0 ]]; then
    err "❌ Error occurred (exit code $exit_code), cleaning up..."
    rm -rf "./pdfs/"
  else
    info "✅ Exited cleanly"
  fi
}
trap on_exit EXIT

# find pdfs into array
files=($(find . -type f -name "*.pdf"))

if [[ ${#files[@]} -eq 0 ]]; then
    warn "Could not find any *.pdf files!"
    rmdir ./pdfs/ 2>/dev/null || true
    exit 0
fi

# ensure output dir exists
mkdir -p "./pdfs/"

for file in $files; do
    info "Found $file."
    cp "$file" ./pdfs/
    info "Copied into './pdfs/': $file"
done

cd "./pdfs/"
ls

