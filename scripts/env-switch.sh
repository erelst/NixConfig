# Muat dev shell flake di shell saat ini (harus di-source, bukan di-exec).
# Pemakaian: env-switch rust-env   (fungsi bash dari Home Manager)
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
  local v had=0
  if [[ -n "${NIX_ENV_SWITCH_SESSION:-}" || -f "$STATE_DIR/active" ]]; then
    had=1
  fi
  if [[ -f "$STATE_DIR/unset-vars" ]]; then
    while read -r v; do
      [[ -z "$v" || "$v" == PATH || "$v" == XDG_DATA_DIRS ]] && continue
      unset "$v" 2>/dev/null || true
    done < "$STATE_DIR/unset-vars"
  fi
  if [[ -n "${NIX_ENV_SWITCH_BASE_SAVED:-}" ]]; then
    PATH="${NIX_ENV_SWITCH_BASE_PATH}"
    export PATH
    if [[ -n "${NIX_ENV_SWITCH_BASE_XDG_DATA_DIRS:-}" ]]; then
      export XDG_DATA_DIRS="${NIX_ENV_SWITCH_BASE_XDG_DATA_DIRS}"
    else
      unset XDG_DATA_DIRS
    fi
  elif [[ $had -eq 1 ]]; then
    :
  fi
  unset NIX_ENV_SWITCH_SESSION
  unset NIX_ENV_SWITCH_BASE_SAVED NIX_ENV_SWITCH_BASE_PATH NIX_ENV_SWITCH_BASE_XDG_DATA_DIRS
  rm -rf "$STATE_DIR"
  if [[ $had -eq 1 ]]; then
    echo "env-switch: off (PATH/XDG dikembalikan; state fuzzel dibersihkan)"
  else
    echo "env-switch: tidak ada sesi (direnv aktif? cd keluar folder env atau tab baru)"
  fi
}

_attr_for_id() {
  awk -F'\t' -v id="$1" '$1 == id { print $2; exit }' "$REGISTRY"
}

_apply_dev_env() {
  local dev_env=$1
  local before after
  before=$(mktemp)
  after=$(mktemp)
  export -p | sed -n 's/^declare -x \([^=]*\)=.*/\1/p' | sort -u > "$before"
  # shellcheck disable=SC1090
  source <(printf '%s\n' "$dev_env")
  export -p | sed -n 's/^declare -x \([^=]*\)=.*/\1/p' | sort -u > "$after"
  comm -13 "$before" "$after" > "$STATE_DIR/unset-vars"
  rm -f "$before" "$after"
}

_load() {
  local attr=$1 id=$2 quiet=${3:-}
  local dev_env share_dirs
  _save_baseline
  if [[ -n "${NIX_ENV_SWITCH_SESSION:-}" && "${NIX_ENV_SWITCH_SESSION}" != "$id" ]]; then
    PATH="${NIX_ENV_SWITCH_BASE_PATH}"
    export PATH
  fi
  mkdir -p "$STATE_DIR"
  if [[ -f "$STATE_DIR/dev-env.sh" && "$(<"$STATE_DIR/attr")" == "$attr" ]]; then
    dev_env="$(<"$STATE_DIR/dev-env.sh")"
  elif ! dev_env="$(nix print-dev-env --profile dev "$FLAKE#$attr" 2>/dev/null)"; then
    echo "env-switch: gagal eval $FLAKE#$attr" >&2
    return 1
  else
    printf '%s\n' "$dev_env" > "$STATE_DIR/dev-env.sh"
    printf '%s\n' "$attr" > "$STATE_DIR/attr"
  fi
  _apply_dev_env "$dev_env"
  share_dirs=$(printf '%s' "$PATH" | tr ':' '\n' | while read -r d; do
    [[ "$d" == */bin && -d "${d%/bin}/share" ]] && printf '%s:' "${d%/bin}/share"
  done)
  [[ -n "$share_dirs" ]] && export XDG_DATA_DIRS="${share_dirs}${XDG_DATA_DIRS:-}"

  printf '%s\n' "$id" > "$STATE_DIR/active"
  printf '%s\n' "${XDG_DATA_DIRS:-}" > "$STATE_DIR/xdg-data-dirs"
  export NIX_ENV_SWITCH_SESSION="$id"
  if [[ -z "$quiet" ]]; then
    echo "env-switch: $id aktif (semua terminal + fuzzel via state)"
  fi
}

_restore() {
  local id attr
  [[ -n "${NIX_ENV_SWITCH_SESSION:-}" ]] && return 0
  [[ -f "$STATE_DIR/active" ]] || return 0
  id="$(<"$STATE_DIR/active")"
  [[ -n "$id" ]] || return 0
  attr="$(_attr_for_id "$id")"
  [[ -n "$attr" ]] || return 0
  _load "$attr" "$id" quiet
  if [[ -f "$STATE_DIR/xdg-data-dirs" ]]; then
    export XDG_DATA_DIRS="$(<"$STATE_DIR/xdg-data-dirs")"
  fi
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
    elif [[ -f "$STATE_DIR/active" ]]; then
      echo "State fuzzel: $(cat "$STATE_DIR/active") (terminal baru ikut restore)"
    else
      echo "Tidak ada env dev dari env-switch di shell ini"
    fi
    ;;
  list)
    awk -F'\t' 'BEGIN { print "id\tlabel" } { print $1 "\t" $4 }' "$REGISTRY"
    ;;
  __restore__)
    _restore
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
