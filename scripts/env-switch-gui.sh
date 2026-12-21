# Pilih lingkungan lewat fuzzel (harus di-source / fungsi env-switch-gui).
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  echo "env-switch-gui: jalankan sebagai fungsi bash (env-switch-gui), bukan exec langsung" >&2
  exit 1
fi

FLAKE="${NIXCONFIG_FLAKE:-$HOME/NixConfig}"
REGISTRY="$FLAKE/environments/registry.tsv"
ENV_SWITCH_SH="${ENV_SWITCH_SH:-$HOME/.local/bin/env-switch.sh}"

if ! command -v fuzzel >/dev/null; then
  echo "env-switch-gui: fuzzel tidak ada di PATH" >&2
  return 1 2>/dev/null || exit 1
fi

lines=$(mktemp)
trap 'rm -f "$lines"' EXIT

awk -F'\t' '{ printf "%s\t%s\n", $4, $1 }' "$REGISTRY" > "$lines"
printf 'Matikan (off)\t\toff\n' >> "$lines"
cur=$(source "$ENV_SWITCH_SH" status 2>/dev/null | sed -n 's/^Aktif di shell ini: //p')
[[ -n "$cur" ]] && printf 'Status: %s\t\tstatus\n' "$cur" >> "$lines"

pick=$(cut -f1 "$lines" | fuzzel --dmenu --prompt "env: ")
[[ -z "$pick" ]] && { return 0 2>/dev/null || exit 0; }

id=$(awk -F'\t' -v p="$pick" '$1==p {print $2; exit}' "$lines")
[[ -z "$id" ]] && { return 0 2>/dev/null || exit 0; }

case "$id" in
  status) source "$ENV_SWITCH_SH" status ;;
  off) source "$ENV_SWITCH_SH" off ;;
  *) source "$ENV_SWITCH_SH" "$id" ;;
esac
