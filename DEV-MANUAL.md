# DEV-MANUAL — arsitektur flake & menambah environment

Untuk penggunaan sehari-hari lihat [USER-MANUAL.md](./USER-MANUAL.md).

## Arsitektur singkat

```text
flake.nix          # inputs, nixosConfigurations, homeConfigurations, devShells
packages.nix       # hybrid systemPkgs (unstable) + userPkgs (stable)
hosts/linux/       # modul NixOS host `linux` / alias `mainFlake`
home/erel/         # Home Manager (niri.nix, env-switch.nix)
environments/      # registry.nix + registry.tsv (metadata untuk CLI)
shells/            # definisi mkShell per lingkungan
scripts/           # env-switch, env-switch-gui, bootstrap (dipasang lewat HM)
```

```mermaid
flowchart LR
  flake[flake.nix]
  flake --> hosts[hosts/linux]
  flake --> home[home/erel]
  flake --> shells[shells/*.nix]
  shells --> devShells[devShells output]
  registry[environments/registry.tsv] --> envSwitch[env-switch CLI]
  devShells --> envSwitch
  devShells --> direnv[.envrc di Rust_ENV / Heroic]
```

## Output devShell saat ini

| Flake attr | File | Catatan |
|------------|------|----------|
| `rust-env` | `shells/rust-web.nix` | Nama utama |
| `rust-web` | alias ke `rust-env` | Kompatibilitas lama |
| `heroic` | `shells/heroic.nix` | Gaming Wayland |
| `all` | `shells/all.nix` | Gabungan rust-env + heroic (`inputsFrom`) |
| `default` | sama dengan `rust-env` | |

## Menambah environment baru

1. **Shell:** buat `shells/<id>.nix` dengan fungsi `{ pkgs, ... }: pkgs.mkShell { ... }`.
2. **Flake:** daftarkan di `devShells.x86_64-linux.<id>` di dalam `let` di `flake.nix` (ikuti pola `heroic` / `rustDevShell`).
3. **Registry:** tambah baris di `environments/registry.tsv`:
   ```text
   my-id\tmy-id\tMy_Workdir\tLabel untuk fuzzel
   ```
   dan entri opsional di `environments/registry.nix` (dokumentasi).
4. **Folder kerja (opsional):** jika pakai direnv, buat `~/<Workdir>/.envrc`:
   ```bash
   use flake ~/NixConfig#my-id
   ```
   Bootstrap HM hanya mengurus `Rust_ENV` dan `Heroic`; folder baru Anda buat manual atau perluas `scripts/bootstrap-workspace-envs.sh`.
5. **Gabungan `all`:** jika env baru harus ikut `env-switch all`, perbarui `shells/all.nix` (`inputsFrom` + `shellHook` yang diperlukan).
6. **Validasi:**
   ```bash
   nix flake check ~/NixConfig
   nix develop ~/NixConfig#my-id --command true
   env-switch list   # setelah HM switch
   ```
7. **Dokumentasi:** USER-MANUAL bagian registry + contoh manual `nix develop`.

## Konvensi

- **Id CLI** = nama attr devShell (kebab-case), kecuali folder kerja boleh PascalCase (`Rust_ENV`, `Heroic`).
- **`NIXCONFIG_FLAKE`:** default `~/NixConfig`; di-set lewat HM `env-switch.nix`.
- **Rust toolchain:** `RUSTUP_HOME` / `CARGO_HOME` di `~/Rust_ENV/.rustup` dan `.cargo` (bukan `$PWD`).
- **nixConfig:** substituter di `flake.nix` (sama seperti flake lama `NewRust`); tidak pakai `gitignoreSource` di devShell (flake eval hanya repo NixConfig, bukan tree proyek).

## Home Manager: env-switch.nix

- Memasang `~/.local/bin/env-switch.sh` + fungsi bash `env-switch` / `env-switch-gui` (bukan exec langsung).
- `home.activation.bootstrapWorkspaceEnvs` menjalankan `bootstrap-workspace-envs.sh` (rename, `.envrc`, `direnv allow`).
- Alias: `env`, `env-off`, `env-gui`.

## Rebuild yang disarankan setelah mengubah modul

```bash
sudo nixos-rebuild switch --flake ~/NixConfig#mainFlake
# atau hanya HM:
home-manager switch --flake ~/NixConfig#home@niri
```

`mainFlake` sudah menyertakan Home Manager untuk user `erel` (sama seperti sebelum refactor monolitik), selama rebuild memakai output itu.
