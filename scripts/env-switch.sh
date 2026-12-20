# Muat dev shell flake di shell saat ini (harus di-source, bukan di-exec).
# Pemakaian: env-switch rust-env   (fungsi bash dari Home Manager)
set -euo pipefail

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  echo "env-switch: jalankan sebagai fungsi bash (env-switch …), bukan ./env-switch.sh" >&2
  echo "  Atau: source ~/.local/bin/env-switch.sh rust-env" >&2
  exit 1
fi

FLAKE="${NIXCONFIG_FLAKE:-$HOME/NixConfig}"
REGISTRY="$FLAKE/environments/registry.tsv"

_save_baseline() {
  if [[ -z "${NIX_ENV_SWITCH_BASE_SAVED:-}" ]]; then
    export NIX_ENV_SWITCH_BASE_SAVED=1
    export NIX_ENV_SWITCH_BASE_PATH="$PATH"
  fi
}

_off() {
  if [[ -n "${NIX_ENV_SWITCH_SESSION:-}" ]]; then
    PATH="${NIX_ENV_SWITCH_BASE_PATH}"
    export PATH
    unset NIX_ENV_SWITCH_SESSION
    echo "env-switch: off (shell ini)"
  else
    echo "env-switch: tidak ada sesi di shell ini"
  fi
}

_attr_for_id() {
  local id=$1
  local rid attr
  while IFS=$'\t' read -r rid attr _ _; do
    if [[ "$rid" == "$id" ]]; then
      echo "$attr"
      return 0
    fi
  done < "$REGISTRY"
  return 1
}

_load() {
  local attr=$1
  local id=$2
  _save_baseline
  if [[ -n "${NIX_ENV_SWITCH_SESSION:-}" && "${NIX_ENV_SWITCH_SESSION}" != "$id" ]]; then
    PATH="${NIX_ENV_SWITCH_BASE_PATH}"
    export PATH
  fi
  if ! nix print-dev-env --profile dev "$FLAKE#$attr" > /dev/null 2>&1; then
    echo "env-switch: gagal eval $FLAKE#$attr" >&2
    return 1
  fi
  # shellcheck disable=SC1090
  # shellcheck disable=SC1090
  source <(nix print-dev-env --profile dev "$FLAKE#$attr")
  export NIX_ENV_SWITCH_SESSION="$id"
  echo "env-switch: $id aktif (hanya terminal ini)"
}

usage() {
  echo "Pemakaian: env-switch {rust-env|heroic|all|off|status|list}"
  echo "Flake: $FLAKE"
}

cmd="${1:-}"
case "$cmd" in
  "") usage; exit 0 ;;
  -h | --help) usage; exit 0 ;;
  off) _off ;;
  status)
    if [[ -n "${NIX_ENV_SWITCH_SESSION:-}" ]]; then
      echo "Aktif di shell ini: $NIX_ENV_SWITCH_SESSION"
    else
      echo "Tidak ada env dev dari env-switch di shell ini"
    fi
    ;;
  list)
    echo "id\tlabel"
    while IFS=$'\t' read -r id _ _ label; do
      printf '%s\t%s\n' "$id" "$label"
    done < "$REGISTRY"
    ;;
  *)
    attr="$(_attr_for_id "$cmd")" || {
      echo "env-switch: id tidak dikenal: $cmd" >&2
      usage
      exit 1
    }
    _load "$attr" "$cmd"
    ;;
esac
