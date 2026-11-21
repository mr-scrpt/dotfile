#!/usr/bin/env bash
# Синхронизация предустановленных workspace с файловой системой.
#   dotfile, config  — вкладки генерируются по каталогам (только НОВЫЕ каталоги)
#   dialog, shopping — создаются с одной вкладкой в корне, дальше вкладки ведёт пользователь
# Вызывается: на старте сервера, по workspace.focused, по tab.created,
# по хоткею (action "sync") и вручную: bash sync.sh [dotfile|config|manual|all]
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
source ./lib.sh

event_id() { printf '%s' "${HERDR_PLUGIN_EVENT_JSON:-}" | jq -r ".. | .$1? // empty" | head -n1; }

# Новая вкладка в dialog/shopping -> в корень workspace. Без лока: трогает только
# ручные workspace, которые синк не наполняет.
if [ "${HERDR_PLUGIN_EVENT:-}" = "tab.created" ]; then
  tab_id=$(event_id tab_id)
  [ -n "$tab_id" ] && anchor_tab "$tab_id"
  exit 0
fi

# One sync at a time: on server start herdr (0.9+) fires the startup hook and
# workspace.focused together; two parallel runs both see a tab as missing and
# create it twice.
exec 9>"${XDG_RUNTIME_DIR:-/tmp}/herdr-devspace-sync.lock"
flock 9

target="${1:-all}"

# Событие workspace.focused: синхронизируем только тот workspace, куда пришли.
if [ "${HERDR_PLUGIN_EVENT:-}" = "workspace.focused" ] && [ -n "${HERDR_PLUGIN_EVENT_JSON:-}" ]; then
  ws_id=$(event_id workspace_id)
  label=$(hj workspace list | jq -r --arg id "$ws_id" \
    '.result.workspaces[] | select(.workspace_id == $id) | .label')
  case "$label" in
    dotfile|config) target=$label ;;
    *) exit 0 ;;
  esac
fi

case "$target" in
  dotfile) sync_dotfile ;;
  config)  sync_config ;;
  manual)  sync_manual ;;
  all)     sync_dotfile; sync_config; sync_manual ;;
  *) echo "usage: sync.sh [dotfile|config|manual|all]" >&2; exit 2 ;;
esac

# Тост показываем только при явном вызове (хоткей/CLI); по событию focus и на старте — молча.
[ "${HERDR_PLUGIN_EVENT:-}" = "" ] && notify_sync
exit 0
