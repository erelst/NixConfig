# Muat dev shell flake di shell saat ini (harus di-source, bukan di-exec).
# Pemakaian: env-switch rust-env   (fungsi bash dari Home Manager)
# ponytail: tulis file di ~/.local/bin, source lewat fungsi bash; sigil dihapus karena shell kini hanya dimuat di shell interaktif.
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  echo "env-switch: jalankan sebagai fungsi bash (env-switch …), bukan ./env-switch.sh" >&2
  echo "  Atau: source ~/.local/bin/env-switch.sh rust-env" >&2
  exit 1
fi

FLAKE="${NIXCONFIG_FLAKE:-$HOME/NixConfig}"
REGISTRY="$FLAKE/environments/registry.tsv"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/nix-env-switch"

_save_baseline() {
  if [[ -z "${NIX_ENV_SWITCH_BASE_SAVED:-}" ]]; then
    export NIX_ENV_SWITCH_BASE_SAVED=1
    export NIX_ENV_SWITCH_BASE_PATH="$PATH"
    export NIX_ENV_SWITCH_BASE_XDG_DATA_DIRS="${XDG_DATA_DIRS:-}"
  fi
}

_off() {
  if [[ -n "${NIX_ENV_SWITCH_SESSION:-}" ]]; then
    PATH="${NIX_ENV_SWITCH_BASE_PATH}"
    export PATH
    if [[ -n "${NIX_ENV_SWITCH_BASE_XDG_DATA_DIRS:-}" ]]; then
      export XDG_DATA_DIRS="${NIX_ENV_SWITCH_BASE_XDG_DATA_DIRS}"
    else
      unset XDG_DATA_DIRS
    fi
    unset NIX_ENV_SWITCH_SESSION
    rm -rf "$STATE_DIR"
    echo "env-switch: off (shell ini; variabel shellHook bisa masih terset, buka tab baru atau exec bash jika perlu bersih penuh)"
  else
    echo "env-switch: tidak ada sesi env-switch di shell ini (direnv? cukup cd keluar folder atau direnv reload)"
  fi
}

_attr_for_id() {
  awk -F'\t' -v id="$1" '$1 == id { print $2; exit }' "$REGISTRY"
}

_load() {
  local attr=$1 id=$2 dev_env share_dirs d
  _save_baseline
  if [[ -n "${NIX_ENV_SWITCH_SESSION:-}" && "${NIX_ENV_SWITCH_SESSION}" != "$id" ]]; then
    PATH="${NIX_ENV_SWITCH_BASE_PATH}"
    export PATH
  fi
  if ! dev_env="$(nix print-dev-env --profile dev "$FLAKE#$attr" 2>/dev/null)"; then
    echo "env-switch: gagal eval $FLAKE#$attr" >&2
    return 1
  fi
  # shellcheck disable=SC1090
  source <(printf '%s\n' "$dev_env")
  # ponytail: print-dev-env sudah eval shellHook sendiri; jangan eval ulang
  # Desktop entry dari paket dev shell (heroic, gamescope, dll.) agar terlihat fuzzel
  share_dirs=$(printf '%s' "$PATH" | tr ':' '\n' | while read -r d; do
    [[ "$d" == */bin && -d "${d%/bin}/share" ]] && printf '%s:' "${d%/bin}/share"
  done)
  [[ -n "$share_dirs" ]] && export XDG_DATA_DIRS="${share_dirs}${XDG_DATA_DIRS:-}"

  mkdir -p "$STATE_DIR"
  printf '%s\n' "$id" > "$STATE_DIR/active"
  printf '%s\n' "${XDG_DATA_DIRS:-}" > "$STATE_DIR/xdg-data-dirs"
  export NIX_ENV_SWITCH_SESSION="$id"
  echo "env-switch: $id aktif (hanya terminal ini)"
}

usage() {
  echo "Pemakaian: env-switch {rust-env|heroic|all|off|status|list}"
  echo "Flake: $FLAKE"
}

cmd="${1:-}"
case "$cmd" in
  "") usage ; return 0 ;;
  -h | --help) usage ;;
  off) _off ;;
  status)
    if [[ -n "${NIX_ENV_SWITCH_SESSION:-}" ]]; then
      echo "Aktif di shell ini: $NIX_ENV_SWITCH_SESSION"
    else
      echo "Tidak ada env dev dari env-switch di shell ini"
    fi
    ;;
  list)
    awk -F'\t' 'BEGIN { print "id\tlabel" } { print $1 "\t" $4 }' "$REGISTRY"
    ;;
  *)
    attr="$(_attr_for_id "$cmd")"
    if [[ -z "$attr" ]]; then
      echo "env-switch: id tidak dikenal: $cmd" >&2
      usage
      return 1
    fi
    _load "$attr" "$cmd"
    ;;
esac
