# ─── Logging ─────────────────────────────────────────────────────────────
local _reset='\033[0m'
local _bold='\033[1m'
local _dim='\033[2m'

log() {
  local level="$1"; shift
  local msg="$@"
  local timestamp=$(date '+%Y-%m-%d %H:%M:%S')

  local level_color
  case $level in
    INFO)  level_color='\033[34m' ;;   # blue
    WARN)  level_color='\033[33m' ;;   # yellow
    ERRO) level_color='\033[91m'; msg_color='\033[91m' ;;
    RCMD)  level_color='\033[32m' ;;   # green
  esac

  echo -e "${_dim}[${timestamp}]${_reset} ${level_color}${_bold}[${level}]${_reset}: ${msg}"
}

info()  { log "INFO"  "$@" }
warn()  { log "WARN"  "$@" }
err()   { log "ERRO" "$@" }
cmd()   { log "RCMD"  "$@" }

input() {
  local msg="$@"
  local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
  echo -ne "${_dim}[${timestamp}]${_reset} ${_bold}\033[35m[INPUT]${_reset}: ${msg} "
}
