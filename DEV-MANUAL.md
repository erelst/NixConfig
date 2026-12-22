# Panduan developer — NixConfig

**Untuk siapa:** Anda yang mengedit `flake.nix`, menambah dev shell, atau men-debug eval Nix.

**Untuk pemakaian harian** (rebuild, env-switch, direnv) → [USER-MANUAL.md](./USER-MANUAL.md).

---

## Tujuan repo dalam satu kalimat

`flake.nix` mengekspor **satu host NixOS**, **satu profil Home Manager**, dan **beberapa dev shell** yang dipakai lewat `env-switch`, `nix develop`, atau direnv di `~/Rust_ENV` / `~/Heroic`.

---

## Peta folder (apa yang disentuh saat mengubah X)

| Anda mengubah… | File / folder | Output flake yang terpengaruh |
|----------------|---------------|-------------------------------|
| Kernel, audio, steam OS, docker | `hosts/linux/default.nix` | `#mainFlake`, `#linux` |
| Hardware khusus mesin | `hosts/linux/hardware-configuration.nix` | sama |
| Waybar, niri, kitty, bash | `home/erel/niri.nix` | HM via rebuild atau `#home@niri` |
| env-switch, bootstrap folder | `home/erel/env-switch.nix` + `scripts/` | HM activation |
| Paket sistem vs aplikasi user | `packages.nix` | `systemPackages` / `home.packages` |
| Isi lingkungan Rust / gaming | `shells/rust-web.nix`, `shells/heroic.nix`, `shells/all.nix` | `#rust-env`, `#heroic`, `#all` |
| Nama env di CLI/GUI | `environments/registry.tsv` | Hanya metadata untuk skrip (bukan eval Nix) |

```mermaid
flowchart TB
  flake[flake.nix]
  flake --> hosts[hosts/linux]
  flake --> hm[home/erel/*.nix]
  flake --> shells[shells]
  shells --> out[devShells]
  registry[registry.tsv] --> cli[env-switch.sh]
  out --> cli
  out --> direnv[.envrc]
```

---

## Output flake (referensi cepat)

### NixOS / Home Manager

| Attr | Keterangan |
|------|------------|
| `nixosConfigurations.linux` | Host resmi |
| `nixosConfigurations.mainFlake` | **Alias identik** — dipakai MCP & kebiasaan lama |
| `homeConfigurations.home@niri` | HM tanpa rebuild OS penuh |

### devShells (`x86_64-linux`)

| Attr | Sumber | Catatan |
|------|--------|---------|
| `rust-env` | `shells/rust-web.nix` | Nama utama |
| `rust-web` | alias `rustDevShell` | Kompatibilitas skrip lama |
| `heroic` | `shells/heroic.nix` | Butuh input `umu` |
| `all` | `shells/all.nix` | `inputsFrom` rust + heroic + hook gabungan |
| `default` | sama dengan `rust-env` | |

`rustDevShell` didefinisikan di dalam blok `let` di `flake.nix` (bukan di atribut set `in { }`).

---

## Resep: menambah lingkungan dev baru

Contoh id: `my-tool` — ganti sesuai kebutuhan Anda.

### Langkah 1 — Definisikan shell

Buat `shells/my-tool.nix`:

```nix
{ pkgs, ... }:
pkgs.mkShell {
  packages = with pkgs; [ /* alat */ ];
  shellHook = ''
    echo "my-tool shell"
  '';
}
```

### Langkah 2 — Daftarkan di flake

Di `flake.nix`, dalam `let`, tambahkan impor; di `devShells.${vars.system}`:

```nix
my-tool = import ./shells/my-tool.nix { pkgs = pkgs-unstable; };
```

### Langkah 3 — Registry (agar muncul di `env-switch list` / GUI)

Satu baris di `environments/registry.tsv` (kolom tab):

```text
my-tool	my-tool	My_Tooldir	Label di fuzzel
```

Opsional: entri di `environments/registry.nix` untuk dokumentasi.

### Langkah 4 — Folder kerja + direnv (opsional)

```bash
mkdir -p ~/My_Tooldir
echo 'use flake ~/NixConfig#my-tool' > ~/My_Tooldir/.envrc
cd ~/My_Tooldir && direnv allow
```

Bootstrap HM mengurus `Rust_ENV`, `Heroic` (canonical `.envrc`), dan `Games/Heroic` (`source_env` ke `~/Heroic/.envrc` jika folder prefix ada). Folder baru = manual atau perluas `scripts/bootstrap-workspace-envs.sh`.

### Langkah 5 — Ikut `env-switch all`? (opsional)

Hanya jika env baru harus ada bersama Rust+gaming: edit `shells/all.nix` (`inputsFrom` + variabel di `shellHook`).

### Langkah 6 — Validasi

```bash
nix flake check ~/NixConfig
nix develop ~/NixConfig#my-tool --command true
home-manager switch --flake ~/NixConfig#home@niri   # agar skrip terbaru
env-switch list    # harus tampil my-tool
```

Update USER-MANUAL bagian "pilih situasi" jika env ini penting untuk pengguna.

---

## Konvensi yang sudah dipakai

| Topik | Aturan |
|-------|--------|
| Id CLI | kebab-case, sama dengan attr `devShells` |
| Folder kerja | PascalCase/snake boleh beda (`Rust_ENV` vs `rust-env`) |
| Rustup | `RUSTUP_HOME` / `CARGO_HOME` = `$HOME/Rust_ENV/.rustup` (`.cargo`) |
| Hybrid pkgs | Unstable untuk sistem/build; stable untuk GUI user (`packages.nix`) |
| `NIXCONFIG_FLAKE` | Set di `env-switch.nix` ke `~/NixConfig` |
| env-switch | **Fungsi bash** yang `source` `env-switch.sh` — jangan exec skrip langsung |
| Binary cache | substituter + keys di `hosts/linux/default.nix` (`nix.settings`); tidak ada `nixConfig` di flake, tidak ada `gitignoreSource` di devShell |
| posthog broken | `problems.handlers.posthog.broken = "ignore"` di import unstable (untuk eval shell) |
| trunk / cargo-leptos | Dari `pkgs-stable` di `rust-web.nix` (hindari build dari sumber di unstable) |

---

## Modul Home Manager: env-switch

File: `home/erel/env-switch.nix` (di-import dari `niri.nix`).

| Mekanisme | Fungsi |
|-----------|--------|
| `home.file.".local/bin/env-switch.sh"` | Logika switch (harus di-source) |
| `home.file.".local/bin/fuzzel"` | Wrapper: meneruskan `XDG_DATA_DIRS` dari state ke binary fuzzel Nix (`pkgs.fuzzel`) agar fuzzel global melihat aplikasi env aktif |
| `programs.bash.initExtra` | Definisi fungsi `env-switch` / `env-switch-gui` |
| `home.activation.bootstrapWorkspaceEnvs` | Rename folder, `.envrc`, `direnv allow` |
| Alias | `env`, `env-off`, `env-gui` |

---

## Setelah mengubah kode Nix

```bash
# Cek evaluasi tanpa switch
nix flake check ~/NixConfig
nixos-rebuild build --flake ~/NixConfig#mainFlake

# Terapkan (pilih salah satu atau keduanya)
sudo nixos-rebuild switch --flake ~/NixConfig#mainFlake
home-manager switch --flake ~/NixConfig#home@niri
```

Rebuild `#mainFlake` sudah memuat HM user `erel` di dalamnya. `home-manager switch` terpisah berguna jika Anda hanya menyentuh `home/` dan ingin iterasi cepat.

### Memperbarui input

```bash
cd ~/NixConfig
nix flake update                 # semua input
nix flake update nixpkgs         # satu input
sudo nixos-rebuild switch --flake ~/NixConfig#mainFlake
```

Jalankan hanya dari root flake (`~/NixConfig`). Folder kerja `~/Rust_ENV` dan `~/Heroic` tidak punya `flake.nix`; `nix flake update` di sana tidak akan menemukan flake. Setelah lock berubah, nix-direnv rebuild profil pada `cd` berikutnya dan `env-switch` memakai lock baru saat dipanggil.

### Catatan `gitignoreSource`

Di flake lama `NewRust`, `src = pkgs.nix-gitignore.gitignoreSource [] ./.` ada tetapi tidak pernah dipakai `mkShell`. Flake baru tidak menyalin tree proyek, jadi tidak memerlukannya. Tambahkan hanya jika membuat derivasi paket yang menyalin seluruh tree proyek.

---

## Checklist sebelum commit

- [ ] `nix flake check ~/NixConfig`
- [ ] `nix develop` untuk shell yang Anda ubah
- [ ] Jika registry berubah: `env-switch list` menampilkan id baru
- [ ] USER-MANUAL / README jika perilaku user-facing berubah
- [ ] Tidak commit `result`, `.direnv`, `.rustup` di dalam repo
