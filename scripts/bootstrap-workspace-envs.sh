#!/usr/bin/env bash
# Idempotent: rename folder kerja lama, pasang .envrc, direnv allow.
set -euo pipefail

HOME_DIR="${HOME}"
FLAKE="${NIXCONFIG_FLAKE:-$HOME_DIR/NixConfig}"
LOG_TAG="[nix-env-bootstrap]"

msg() { echo "$LOG_TAG $*"; }

migrate_dir() {
  local from=$1 to=$2
  if [[ -d "$HOME_DIR/$from" && ! -e "$HOME_DIR/$to" ]]; then
    mv "$HOME_DIR/$from" "$HOME_DIR/$to"
    msg "Pindah ~/$from → ~/$to"
  elif [[ -d "$HOME_DIR/$from" && -d "$HOME_DIR/$to" ]]; then
    msg "Lewati: ~/$from dan ~/$to keduanya ada (bersihkan manual jika perlu)"
  elif [[ -d "$HOME_DIR/$to" ]]; then
    msg "OK: ~/$to sudah ada"
  fi
}

write_envrc() {
  local dir=$1 flake_attr=$2
  local path="$HOME_DIR/$dir/.envrc"
  local want="use flake ~/NixConfig#$flake_attr"
  if [[ ! -f "$path" ]]; then
    printf '%s\n' "$want" > "$path"
    msg "Buat $path"
  elif ! grep -qxF "$want" "$path" 2>/dev/null; then
    if grep -q 'use flake' "$path"; then
      printf '%s\n' "$want" > "$path"
      msg "Perbarui $path"
    fi
  else
    msg "Sudah OK: $path"
  fi
  if command -v direnv >/dev/null && [[ -f "$path" ]]; then
    (cd "$HOME_DIR/$dir" && direnv allow) && msg "direnv allow ~/$dir" || true
  fi
}

# Prefix data game Heroic: satu definisi flake lewat ~/Heroic/.envrc (bukan share .direnv/).
write_games_heroic_envrc() {
  local canonical="$HOME_DIR/Heroic/.envrc"
  local path="$HOME_DIR/Games/Heroic/.envrc"
  local want="source_env $HOME_DIR/Heroic/.envrc"
  if [[ ! -f "$canonical" ]]; then
    msg "Lewati Games/Heroic: belum ada $canonical"
    return 0
  fi
  if [[ ! -f "$path" ]]; then
    printf '%s\n' "$want" > "$path"
    msg "Buat $path (source_env Heroic)"
  elif ! grep -qxF "$want" "$path" 2>/dev/null; then
    printf '%s\n' "$want" > "$path"
    msg "Perbarui $path → source_env Heroic"
  else
    msg "Sudah OK: $path"
  fi
  if command -v direnv >/dev/null && [[ -f "$path" ]]; then
    (cd "$HOME_DIR/Games/Heroic" && direnv allow) && msg "direnv allow ~/Games/Heroic" || true
  fi
}

# Rust toolchain lokal mengikuti rename folder
if [[ -d "$HOME_DIR/NewRust/.rustup" && ! -d "$HOME_DIR/Rust_ENV/.rustup" ]]; then
  mkdir -p "$HOME_DIR/Rust_ENV"
  mv "$HOME_DIR/NewRust/.rustup" "$HOME_DIR/Rust_ENV/" 2>/dev/null || true
  mv "$HOME_DIR/NewRust/.cargo" "$HOME_DIR/Rust_ENV/" 2>/dev/null || true
  msg "Pindah .rustup/.cargo ke Rust_ENV jika ada"
fi

migrate_dir NewRust Rust_ENV
migrate_dir heroic Heroic

[[ -d "$HOME_DIR/Rust_ENV" ]] && write_envrc Rust_ENV rust-env
[[ -d "$HOME_DIR/Heroic" ]] && write_envrc Heroic heroic
[[ -d "$HOME_DIR/Games/Heroic" ]] && write_games_heroic_envrc

msg "Selesai"
