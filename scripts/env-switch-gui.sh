# Pilih lingkungan lewat fuzzel (harus di-source / fungsi env-switch-gui).
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  echo "env-switch-gui: jalankan sebagai fungsi bash (env-switch-gui), bukan exec langsung" >&2
  exit 1
fi

FLAKE="${NIXCONFIG_FLAKE:-$HOME/NixConfig}"
REGISTRY="$FLAKE/environments/registry.tsv"
ENV_SWITCH_SH="${ENV_SWITCH_SH:-$HOME/.local/bin/env-switch.sh}"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/nix-env-switch"

if ! command -v fuzzel >/dev/null; then
  echo "env-switch-gui: fuzzel tidak ada di PATH" >&2
  return 1 2>/dev/null || exit 1
fi

lines=$(mktemp)
trap 'rm -f "$lines"' EXIT

{
  printf 'off\tMatikan env\n'
  awk -F'\t' '{ printf "%s\t%s\n", $1, $4 }' "$REGISTRY"
} > "$lines"
cur="${NIX_ENV_SWITCH_SESSION:-}"
[[ -z "$cur" && -f "$STATE_DIR/active" ]] && cur="$(cat "$STATE_DIR/active")"
[[ -n "$cur" ]] && printf 'status\tStatus: %s\n' "$cur" >> "$lines"

# id\tlabel; tampilkan label, keluarkan id (hindari mismatch fuzzy/parentheses)
id=$(fuzzel --dmenu --with-nth=2 --accept-nth=1 --no-icons --prompt "env: " < "$lines")
id="${id//$'\r'/}"
id="${id#"${id%%[![:space:]]*}"}"
id="${id%"${id##*[![:space:]]}"}"
[[ -z "$id" ]] && { return 0 2>/dev/null || exit 0; }

case "$id" in
  status)
    if declare -f env-switch >/dev/null 2>&1; then env-switch status
    else source "$ENV_SWITCH_SH" status
    fi
    ;;
  off)
    if declare -f env-switch >/dev/null 2>&1; then env-switch off
    else source "$ENV_SWITCH_SH" off
    fi
    ;;
  *)
    if declare -f env-switch >/dev/null 2>&1; then env-switch "$id"
    else source "$ENV_SWITCH_SH" "$id"
    fi
    ;;
esac
