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
  printf 'Matikan (off)\t\toff\n'
  awk -F'\t' '{ printf "%s\t%s\n", $4, $1 }' "$REGISTRY"
} > "$lines"
cur="${NIX_ENV_SWITCH_SESSION:-}"
[[ -z "$cur" && -f "$STATE_DIR/active" ]] && cur="$(cat "$STATE_DIR/active")"
[[ -n "$cur" ]] && printf 'Status: %s\t\tstatus\n' "$cur" >> "$lines"

pick=$(cut -f1 "$lines" | fuzzel --dmenu --prompt "env: ")
pick="${pick#"${pick%%[![:space:]]*}"}"
pick="${pick%"${pick##*[![:space:]]}"}"
[[ -z "$pick" ]] && { return 0 2>/dev/null || exit 0; }

id=$(awk -F'\t' -v p="$pick" '$1==p {print $2; exit}' "$lines")
[[ -z "$id" ]] && {
  echo "env-switch-gui: pilihan tidak cocok: '$pick'" >&2
  return 1 2>/dev/null || exit 1
}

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
