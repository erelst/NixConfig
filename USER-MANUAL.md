# USER-MANUAL — NixConfig

Panduan lengkap repo `~/NixConfig`: sistem, Home Manager, lingkungan dev, **env-switch**, dan **direnv**.

**Developer / menambah shell baru:** [DEV-MANUAL.md](./DEV-MANUAL.md)

---

## Daftar isi

1. [Ringkasan](#1-ringkasan)
2. [Sistem & Home Manager](#2-sistem--home-manager)
3. [Folder kerja Rust_ENV & Heroic](#3-folder-kerja-rust_env--heroic)
4. [env-switch (tanpa cd)](#4-env-switch-tanpa-cd)
5. [direnv (per folder)](#5-direnv-per-folder)
6. [Cache Nix & kecepatan direnv](#6-cache-nix--kecepatan-direnv)
7. [Mesin baru](#7-mesin-baru)
8. [Troubleshooting](#8-troubleshooting)
9. [Referensi perintah manual](#9-referensi-perintah-manual)
10. [FAQ (dari setup & diskusi)](#10-faq-dari-setup--diskusi)

---

## 1. Ringkasan

| Komponen | Lokasi | Fungsi |
|----------|--------|--------|
| NixOS + HM | `hosts/linux/`, `home/erel/` | OS, niri, direnv, env-switch |
| Dev shell | `shells/`, output flake | `rust-env`, `heroic`, `all` |
| Registry | `environments/registry.tsv` | Daftar id untuk `env-switch` / GUI |
| Kerja Rust | `~/Rust_ENV` | Proyek + `.envrc` |
| Kerja gaming dev | `~/Heroic` | `.envrc` gaming tools |

Hybrid paket: **sistem** banyak dari unstable, **user GUI** dari stable (`packages.nix`).

```mermaid
flowchart TB
  subgraph repo [NixConfig]
    F[flake.nix]
    HM[home/erel]
    SH[shells]
  end
  F -->|mainFlake rebuild| OS[NixOS + HM erel]
  OS -->|hook direnv| D[direnv]
  SH -->|env-switch| T[Terminal mana saja]
  SH -->|use flake| D
  D --> RE[Rust_ENV]
  D --> HE[Heroic]
```

**Dua cara masuk dev env (saling melengkapi):**

- **env-switch / env-gui:** dari folder mana pun, **hanya shell itu** (tidak otomatis di terminal lain).
- **direnv:** hanya setelah **`cd ~/Rust_ENV`** atau **`cd ~/Heroic`**.

---

## 2. Sistem & Home Manager

### Rebuild penuh (NixOS + Home Manager sekaligus)

```bash
sudo nixos-rebuild switch --flake ~/NixConfig#mainFlake
```

**Ya:** satu perintah ini memuat Home Manager untuk user `erel` (modul HM di dalam `nixosConfigurations.mainFlake`), seperti konfigurasi monolitik lama.

Alias bash (setelah HM aktif): `reb`, `ncgd`, `nix-switch` (level sistem), `home-switch` (HM saja).

### Hanya Home Manager

```bash
home-manager switch --flake ~/NixConfig#home@niri
```

### Output flake penting

| Output | Nama |
|--------|------|
| NixOS | `linux`, alias **`mainFlake`** |
| HM standalone | `home@niri` |
| Dev shell | `rust-env`, `rust-web` (alias), `heroic`, **`all`**, `default` |

```bash
nix flake show ~/NixConfig
nix flake check ~/NixConfig
```

### Otomatisasi setelah rebuild HM

Home Manager menjalankan **bootstrap** (`scripts/bootstrap-workspace-envs.sh`):

- Rename `~/NewRust` → `~/Rust_ENV`, `~/heroic` → `~/Heroic` jika perlu.
- Pindah `.rustup` / `.cargo` ke `~/Rust_ENV` jika masih di nama lama.
- Tulis/perbarui `.envrc` dan **`direnv allow`** jika `direnv` ada.
- Mencetak `[nix-env-bootstrap] ...` — baca pesan itu; **tidak** menimpa jika kedua folder lama dan baru ada bersamaan.

Memasang: fungsi bash `env-switch` / `env-switch-gui` (mem-`source` `~/.local/bin/env-switch.sh`), variabel `NIXCONFIG_FLAKE=~/NixConfig`.

---

## 3. Folder kerja Rust_ENV & Heroic

| Folder | `.envrc` |
|--------|----------|
| `~/Rust_ENV` | `use flake ~/NixConfig#rust-env` |
| `~/Heroic` | `use flake ~/NixConfig#heroic` |

Tidak ada `flake.nix` lokal; arsip lama ada di `.flake-archive/`.

Rustup lokal: **`~/Rust_ENV/.rustup`** dan **`~/Rust_ENV/.cargo`** (sama saat `env-switch rust-env` dari `~`).

---

## 4. env-switch (tanpa cd)

### Perilaku (sesuai keputusan Anda)

- **Tidak ada persistensi global:** terminal baru **tidak** otomatis dapat env dev.
- **Satu shell = satu profil switch:** `env-switch heroic` setelah `rust-env` **mengganti**, tidak menggabungkan.
- **`env-switch all`:** memuat dev shell flake **`#all`** (gabungan rust-env + heroic dalam satu profil).

### CLI

```bash
env-switch list          # id + label
env-switch rust-env      # Rust / Leptos / Tauri toolchain
env-switch heroic        # gaming Wayland tools
env-switch all           # keduanya digabung (flake #all)
env-switch off           # kembalikan PATH di shell ini
env-switch status
```

Alias: **`env`**, **`env-off`**, **`env-gui`**.

### env-switch-gui (fuzzel)

1. Jalankan **`env-switch-gui`** dari terminal (kitty, dll.).
2. Fuzzel menampilkan label dari registry + **Matikan (off)** + baris status jika ada.
3. Pilihan memanggil `env-switch` dengan id yang sama seperti CLI.
4. Hanya **shell yang membuka GUI** yang berubah.

Bukan panel waybar; cukup fuzzel sesuai permintaan.

### Manual tanpa skrip

```bash
source <(nix print-dev-env --profile dev ~/NixConfig#rust-env)
# heroic / all: ganti #rust-env
```

Untuk “off” manual: buka shell baru atau reset PATH sendiri (switch tidak menyentuh terminal lain).

---

## 5. direnv (per folder)

### Alur

1. Bash dengan integrasi direnv (HM: `programs.direnv` + `nix-direnv`).
2. `cd ~/Rust_ENV` → baca `.envrc` → `use flake ~/NixConfig#rust-env`.
3. nix-direnv cache di `~/Rust_ENV/.direnv/`.

### Sekali per mesin / setelah ubah `.envrc`

```bash
cd ~/Rust_ENV && direnv allow
cd ~/Heroic && direnv allow
```

Bootstrap HM mencoba `direnv allow` untuk Anda setelah rebuild.

### Verifikasi

```bash
cd ~/Rust_ENV && direnv exec . rustc --version
cd ~/Heroic && direnv exec . bash -lc 'echo SDL=$SDL_VIDEODRIVER'
```

### Manual tanpa direnv

```bash
nix develop ~/NixConfig#rust-env --command rustc --version
nix develop ~/NixConfig#heroic --command bash -lc 'echo ok'
nix develop ~/NixConfig#all --command bash -lc 'rustc --version; echo SDL=$SDL_VIDEODRIVER'
```

---

## 6. Cache Nix & kecepatan direnv

### Binary cache (sudah di flake baru)

Di `flake.nix`, blok **`nixConfig`** sama seperti flake lama `NewRust`:

- `cache.nixos.org`
- `nix-community.cachix.org` (+ public keys)

Jika log masih “untrusted substituter”, tambahkan trust di konfigurasi Nix sistem (opsional).

### Apa yang **tidak** dipindah dari flake lama

Flake lama mendefinisikan `gitignoreSource` + `.gitignore` proyek, tetapi **`src` tidak dipakai** di `devShell`. Tidak memengaruhi kecepatan direnv.

Setup baru: `.envrc` menunjuk **`~/NixConfig#…`**, jadi eval flake hanya repo **kecil** NixConfig, bukan seluruh tree `Rust_ENV` (`target/`, `node_modules/`, dll.).

### Cache direnv

Folder `~/<Workdir>/.direnv/` — invalidasi utama saat `flake.nix`, `flake.lock`, atau `.envrc` berubah.

---

## 7. Mesin baru

1. Clone: `git clone git@github.com:erelst/NixConfig.git ~/NixConfig`
2. Sesuaikan `hosts/linux/hardware-configuration.nix` jika hardware beda.
3. `sudo nixos-rebuild switch --flake ~/NixConfig#mainFlake`
4. Restore/buat `~/Rust_ENV` dan `~/Heroic` (bootstrap bisa rename dari nama lama).
5. `cd ~/Rust_ENV && direnv allow` (jika bootstrap belum jalan).
6. Opsional: `~/Android/Sdk` untuk shell Rust.

---

## 8. Troubleshooting

| Gejala | Tindakan |
|--------|----------|
| direnv eval gagal | `nix develop ~/NixConfig#rust-env` — baca error |
| `rustc` tidak ada setelah gagal direnv | Perbaiki eval; `direnv reload` |
| `env-switch` tidak dikenal | `home-manager switch` atau rebuild `#mainFlake` |
| Dua folder NewRust + Rust_ENV | Hapus/satu-kan manual; bootstrap tidak memaksa |
| Cachix diabaikan | Trust substituter di `nix.settings` (opsional) |

```bash
nix log <drv-dari-pesan-error>
```

---

## 9. Referensi perintah manual

```bash
# Sistem
sudo nixos-rebuild switch --flake ~/NixConfig#mainFlake
sudo nixos-rebuild build   --flake ~/NixConfig#mainFlake
home-manager switch --flake ~/NixConfig#home@niri

# Dev shell
nix develop ~/NixConfig#rust-env
nix develop ~/NixConfig#rust-web   # alias
nix develop ~/NixConfig#heroic
nix develop ~/NixConfig#all
nix flake check ~/NixConfig

# env-switch
env-switch {rust-env|heroic|all|off|status|list}
env-switch-gui

# direnv
cd ~/Rust_ENV && direnv allow && direnv reload
cd ~/Rust_ENV && direnv exec . rustc --version
```

---

## 10. FAQ (dari setup & diskusi)

**Apakah `mainFlake` sudah include Home Manager?**  
Ya, satu rebuild `#mainFlake` menerapkan NixOS dan HM `erel`.

**Apakah struktur kode sudah modular?**  
`hosts/linux/`, `home/erel/`, `shells/`, `environments/`, `flake.nix` tipis. Detail di [DEV-MANUAL.md](./DEV-MANUAL.md).

**Bisakah terminal baru langsung direnv tanpa cd?**  
Tidak otomatis. Pakai **`env-switch`** / **`env-gui`** di terminal itu, atau **`cd`** ke `Rust_ENV` / `Heroic`.

**`rust-env` vs `rust-web`?**  
Sama; `rust-web` alias backward-compat.

**Heroic?**  
Folder `~/Heroic`, flake `#heroic`, perintah `env-switch heroic`. Steam di OS tetap di modul NixOS.

**`env-switch rust-env` lalu `heroic` — keduanya aktif?**  
Tidak; **berpindah**. Untuk gabungan pakai **`env-switch all`**.

**Haruskah `--flake` pada rebuild?**  
Ya. Contoh: `sudo nixos-rebuild switch --flake ~/NixConfig#mainFlake`. Tanpa `--flake`, sumber bukan repo modular ini.

**Deprecated:** `~/.config/nix-config` (lihat `MIGRATED.md`), `~/NewRust`/`~/heroic` sebagai nama folder (pindah ke `Rust_ENV`/`Heroic`).

---

**Satu kalimat:** `~/NixConfig` mengatur sistem dan shell; **`env-switch`** untuk terminal saat ini tanpa `cd`; **`cd ~/Rust_ENV` / `~/Heroic`** untuk direnv per folder — tanpa auto-load global di setiap bash baru.
