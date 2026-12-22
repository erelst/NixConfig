# Panduan pengguna NixConfig

Repo `~/NixConfig` mengatur **sistem Anda**, **desktop (niri)**, dan **lingkungan dev** (Rust + gaming). Dokumen ini menjawab: *apa yang harus saya jalankan, kapan, dan apa yang terjadi*.

Mau mengubah flake atau menambah shell baru → [DEV-MANUAL.md](./DEV-MANUAL.md).

---

## Mulai di sini: pilih situasi Anda

| Situasi | Yang Anda lakukan | Hasil |
|---------|-------------------|--------|
| Baru clone / ganti mesin | [Mesin baru](#mesin-baru-checklist) | OS + HM + folder kerja siap |
| Update driver, paket sistem, waybar, niri | `sudo nixos-rebuild switch --flake ~/NixConfig#mainFlake` | NixOS **dan** Home Manager `erel` terpasang |
| Hanya ubah config user (tanpa kernel/servis) | `home-manager switch --flake ~/NixConfig#home@niri` | Profil home saja |
| Butuh `rustc` / trunk **di terminal ini**, tanpa pindah folder | `env-switch rust-env` | Toolchain di shell aktif saja |
| Sedang coding di tree Rust | `cd ~/Rust_ENV` | direnv memuat shell yang sama |
| Butuh heroic/gamescope di terminal | `env-switch heroic` atau `cd ~/Heroic` | Env gaming Wayland |
| Butuh **Rust dan gaming sekaligus** di terminal ini | `env-switch all` | Satu profil gabungan (`#all`) |
| Selesai, mau shell "biasa" lagi | `env-switch off` | Hanya di terminal ini |
| Tidak ingat nama env | `env-gui` | Pilih di fuzzel |

**Ingat:** Setelah `env-switch heroic` / `rust-env`, state disimpan di `~/.local/state/nix-env-switch/`; **shell bash baru** memulihkannya otomatis. Tab yang sudah terbuka tidak berubah sampai Anda switch lagi atau buka tab baru.

---

## Konsep inti (3 menit)

### Satu repo, tiga lapis

1. **Sistem** — kernel, pipewire, steam di OS, dll. (`hosts/linux/`)
2. **User / desktop** — niri, kitty, waybar, hook bash, direnv (`home/erel/`)
3. **Lingkungan dev** — paket khusus coding/gaming (`shells/` → output flake `#rust-env`, `#heroic`, `#all`)

Rebuild `#mainFlake` menyentuh **lapis 1 + 2** (termasuk Home Manager untuk user `erel`). Lapis 3 Anda panggil lewat `env-switch`, `nix develop`, atau direnv.

### Dua pintu masuk ke lingkungan dev

Keduanya memakai **definisi yang sama** di flake; bedanya *cara memicu* dan *cakupan terminal*.

| | **env-switch** | **direnv** (`cd` ke folder) |
|---|----------------|-----------------------------|
| **Memicu** | Perintah `env-switch …` / `env-gui` | `cd ~/Rust_ENV` atau `~/Heroic` |
| **Perlu buka folder?** | Tidak | Ya |
| **Terminal lain ikut?** | Tidak | Hanya shell yang `cd` ke tree itu |
| **Matikan** | `env-switch off` di shell itu | `cd` keluar (atau `direnv reload` setelah ubah flake) |

**Pindah env vs gabung:** `env-switch heroic` setelah `rust-env` **mengganti** profil, bukan menumpuk. Untuk gabungan pakai **`env-switch all`**.

```mermaid
flowchart LR
  subgraph repo [~/NixConfig]
    S[shells/*.nix]
  end
  S --> ES[env-switch]
  S --> DV[direnv .envrc]
  ES --> T1[Terminal saat ini]
  DV --> T2[Shell yang cd ke Rust_ENV / Heroic]
```

---

## Perbarui sistem dan desktop

### Rebuild penuh (disarankan)

```bash
sudo nixos-rebuild switch --flake ~/NixConfig#mainFlake
```

**Apa artinya `--flake ~/NixConfig#mainFlake`?**  
Sumber konfigurasi adalah **repo ini**, bukan channel lama di `/etc/nixos`. `mainFlake` adalah nama output NixOS (alias yang sama dengan `linux`).

**Apakah Home Manager ikut?**  
Ya. Satu perintah di atas menerapkan NixOS **dan** modul Home Manager untuk user `erel`, sama seperti setup monolitik dulu.

**Alias setelah HM aktif:** `reb`, `ncgd`, `nix-switch` (sistem), `home-switch` (HM saja).

### Hanya Home Manager

```bash
home-manager switch --flake ~/NixConfig#home@niri
```

Pakai ini ketika Anda hanya mengubah file di `home/erel/` dan tidak perlu rebuild servis sistem.

### Output flake yang perlu Anda kenal

| Anda ketik | Artinya |
|------------|---------|
| `#mainFlake` atau `#linux` | Konfigurasi mesin penuh |
| `#home@niri` | Profil home standalone |
| `#rust-env` | Shell Rust/Leptos/Tauri (nama utama) |
| `#rust-web` | **Alias** ke `#rust-env` (skrip lama) |
| `#heroic` | Shell alat gaming Wayland |
| `#all` | Gabungan rust-env + heroic |

---

## Folder kerja: `Rust_ENV` dan `Heroic`

| Folder | Isi | `.envrc` |
|--------|-----|----------|
| `~/Rust_ENV` | Proyek Rust, `.rustup`, `.cargo` | `use flake ~/NixConfig#rust-env` |
| `~/Heroic` | Sesi dev gaming (bukan Steam OS) | `use flake ~/NixConfig#heroic` |

- Tidak ada `flake.nix` di dalam folder ini (definisi ada di `~/NixConfig/shells/`).
- Toolchain Rust selalu di **`~/Rust_ENV/.rustup`** dan **`.cargo`**, baik Anda pakai `env-switch rust-env` dari `~` maupun direnv di folder itu.

### Prefix game Heroic (`~/Games/Heroic`)

Data Wine/prefix Heroic (mis. MetaTrader) sering ada di **`~/Games/Heroic`**, bukan di `~/Heroic`.

| Lokasi | Peran | `.envrc` |
|--------|--------|----------|
| `~/Heroic` | Workspace / launcher gaming | `use flake ~/NixConfig#heroic` (**canonical**) |
| `~/Games/Heroic` | Prefix & path terminal dari game | `source_env ~/Heroic/.envrc` |

- **Bukan** share folder `.direnv/` — masing-masing punya cache; isi flake `#heroic` di Nix store yang sama.
- Dua kali **`direnv allow`** (satu per akar path) setelah bootstrap atau ubah `.envrc`.
- Terminal MT5 di bawah `~/Games/Heroic/...`: direnv naik ke `.envrc` di `~/Games/Heroic`, bukan unload.
- Jalankan aplikasi **`heroic`** dari shell dev (wrapper tanpa variabel `DIRENV_*`) agar proses anak tidak membawa state direnv salah.

- Steam/umu di **level OS** tetap dari modul NixOS; shell `heroic` hanya untuk alat di terminal.

**Nama lama:** `NewRust` → `Rust_ENV`, `heroic` → `Heroic`. Bootstrap HM memindahkan jika aman (lihat bawah).

---

## env-switch dan env-gui

### Cara kerja (supaya tidak salah kira)

- Perintah `env-switch` adalah **fungsi bash** (bukan binary). Ia `source` `~/.local/bin/env-switch.sh` yang mengeksekusi `nix print-dev-env` untuk flake yang dipilih.
- **Jangan** menjalankan `~/.local/bin/env-switch.sh` langsung sebagai program; pakai `env-switch rust-env` atau `source ~/.local/bin/env-switch.sh rust-env`. Menjalankannya sebagai program hanya mengubah subshell sementara → PATH hilang saat selesai (gejala `heroic: command not found`).
- Shell **saat ini** langsung berubah; tab kitty lain ikut setelah dibuka ulang lewat restore hook (lihat di atas).
- Desktop entry paket dev shell (`heroic.desktop`, `gamescope`, dll.) ikut masuk `XDG_DATA_DIRS` shell itu; fuzzel global (Mod+Space) memakai state `~/.local/state/nix-env-switch/` agar ikut menampilkannya.
- Setelah `env-switch`, variabel dari `shellHook` (mis. `SDL_VIDEODRIVER=wayland`) juga aktif karena `print-dev-env` menjalankannya.

### Perintah

```bash
env-switch list       # daftar id + label
env-switch rust-env   # Rust / Leptos / Tauri / Android path di shellHook
env-switch heroic     # Heroic, gamescope, mangohud, SDL=wayland, dll.
env-switch all        # keduanya dalam satu profil flake #all
env-switch off        # kembalikan PATH di shell ini
env-switch status     # env switch aktif di shell ini atau tidak
```

Alias: `env`, `env-off`, `env-gui`.

### env-gui (fuzzel)

1. Buka terminal bash (HM sudah memasang hook).
2. Jalankan `env-gui`.
3. Pilih baris (Rust_ENV, Heroic, **Semua**, Matikan).
4. Shell **ini** yang berubah.

Daftar diambil dari `environments/registry.tsv` (4 kolom tab: id, attr, workdir, label).

### Tanpa skrip env-switch

```bash
source <(nix print-dev-env --profile dev ~/NixConfig#rust-env)
# ganti #rust-env → #heroic atau #all
```

---

## direnv (saat Anda bekerja di dalam folder)

### Yang terjadi saat `cd ~/Rust_ENV`

1. direnv membaca `.envrc` → `use flake ~/NixConfig#rust-env`.
2. nix-direnv mengevaluasi shell (pertama kali bisa beberapa menit, lalu cache di `.direnv/`).
3. `rustc`, `trunk`, dll. masuk PATH di shell itu.

### Sekali per mesin atau setelah ubah `.envrc`

```bash
cd ~/Rust_ENV && direnv allow
cd ~/Heroic && direnv allow
```

Setelah `home-manager switch` / rebuild `#mainFlake`, bootstrap HM **mencoba** `direnv allow` untuk Anda.

### Cek bahwa direnv jalan

```bash
cd ~/Rust_ENV && direnv exec . rustc --version
cd ~/Heroic && direnv exec . bash -lc 'echo SDL=$SDL_VIDEODRIVER'
```

Harapan: versi `rustc` muncul; `SDL=wayland` untuk Heroic.

### Tanpa direnv

```bash
nix develop ~/NixConfig#rust-env --command rustc --version
nix develop ~/NixConfig#heroic --command bash -lc 'echo ok'
nix develop ~/NixConfig#all --command bash -lc 'rustc --version; echo SDL=$SDL_VIDEODRIVER'
```

---

## Setelah rebuild: apa yang otomatis

Home Manager menjalankan **bootstrap** (`scripts/bootstrap-workspace-envs.sh`). Anda melihat log `[nix-env-bootstrap] ...`.

| Kondisi | Tindakan bootstrap |
|---------|-------------------|
| Ada `~/NewRust`, belum ada `~/Rust_ENV` | Pindah folder |
| Ada `~/heroic`, belum ada `~/Heroic` | Pindah folder |
| `.rustup` masih di nama lama | Pindah ke `~/Rust_ENV` |
| `.envrc` kosong/salah | Tulis `use flake ~/NixConfig#rust-env` / `#heroic` |
| `direnv` ada di PATH | `direnv allow` |
| **Keduanya** `NewRust` dan `Rust_ENV` ada | **Tidak** digabung — Anda rapikan manual |

Yang terpasang ke akun Anda:

- `~/.local/bin/env-switch.sh`, `env-switch-gui.sh`, wrapper `~/.local/bin/fuzzel` (meneruskan `XDG_DATA_DIRS` env aktif ke fuzzel global)
- Fungsi bash `env-switch`, `env-switch-gui`
- `NIXCONFIG_FLAKE` → path `~/NixConfig`
- State kecil `~/.local/state/nix-env-switch/` (id aktif + var XDG untuk fuzzel; dihapus oleh `env-switch off`)

---

## Cache Nix dan direnv cepat

**Unduh binary, bukan build dari sumber:** substituter `cache.nixos.org` dan `nix-community.cachix.org` (beserta public key) diset di `hosts/linux/default.nix` lewat `nix.settings.substituters` / `nix.settings.trusted-public-keys`. Blok `nixConfig` di `flake.nix` dihapus karena itulah yang memicu prompt `do you want to allow configuration setting …` tiap rebuild.

**Kenapa direnv terasa lebih ringan dari dulu:** `.envrc` menunjuk ke repo **kecil** `~/NixConfig`, bukan seluruh tree proyek dengan `target/` dan `node_modules/`. Dulu di flake `NewRust`, flake berada di **dalam** repo git sehingga hanya 2 file ter-track (`flake.nix`, `flake.lock`) yang ikut ke Nix store; nix-direnv juga hanya invalidasi cache saat file terpantau berubah.

**gitignoreSource:** `pkgs.nix-gitignore.gitignoreSource [] ./.` memang ada di flake lama (`NewRust/.flake-archive/flake.nix`), tetapi **tidak pernah dipakai** oleh `mkShell` — variabel `src` tidak direferensikan. Jadi bukan itu penyebab cache direnv tetap awet; yang bekerja adalah aturan git-track di atas. Di setup baru tidak ada `gitignoreSource` karena flake tidak menyalin tree proyek sama sekali. Baru relevan kalau Anda membuat derivasi paket yang menyalin seluruh tree proyek.

Jika log menulis substituter "untrusted", itu tanda pull dulu di shell user sebelum setting sistem aktif: rebuild `#mainFlake` sekali (prompt kini tidak muncul setelah modul memakai `nix.settings`).

---

## Memperbarui input flake (nixpkgs, home-manager, umu)

Update **selalu dari root flake**, bukan dari `~/Rust_ENV` atau `~/Heroic` (folder itu tidak punya `flake.nix`; `nix flake update` di sana akan gagal).

```bash
cd ~/NixConfig
nix flake update              # semua input
nix flake update nixpkgs      # satu input saja
```

Alurnya:

1. `flake.lock` berubah → nix-direnv mendeteksi saat `cd ~/Rust_ENV` / `~/Heroic` berikutnya dan rebuild profil.
2. Untuk OS/HM: `sudo nixos-rebuild switch --flake ~/NixConfig#mainFlake` (atau `home-manager switch --flake ~/NixConfig#home@niri`).
3. `env-switch` tidak perlu update terpisah: ia membaca `flake.lock` terbaru setiap dipanggil.

Satu `flake.lock` berlaku untuk semua output (sistem, HM, dev shell), jadi update di `~/NixConfig` memperbarui semuanya sekaligus.

---

## Mesin baru (checklist)

1. `git clone git@github.com:erelst/NixConfig.git ~/NixConfig`
2. Sesuaikan `hosts/linux/hardware-configuration.nix` jika hardware beda.
3. `sudo nixos-rebuild switch --flake ~/NixConfig#mainFlake`
4. Pastikan `~/Rust_ENV` dan `~/Heroic` ada (bootstrap bisa rename dari nama lama).
5. Jika perlu: `cd ~/Rust_ENV && direnv allow` (dan Heroic).
6. Opsional: pasang `~/Android/Sdk` untuk build Android di shell Rust.
7. Buka terminal baru, uji: `env-switch rust-env` atau `cd ~/Rust_ENV`.

---

## Kalau ada masalah

| Gejala | Kemungkinan penyebab | Langkah |
|--------|----------------------|---------|
| `env-switch: command not found` | HM belum di-switch setelah update | Rebuild `#mainFlake` atau `home-manager switch` |
| `status` selalu kosong setelah `env-switch` | Menjalankan `.sh` sebagai exec, bukan fungsi | Pakai `env-switch id`, bukan `./env-switch.sh` |
| `heroic: command not found` setelah switch | Skrip lama ter-exec (PATH hilang) | Pastikan `type env-switch` = fungsi; rebuild `#mainFlake` agar HM memasang versi baru |
| Fuzzel global tidak menampilkan aplikasi env | Wrapper fuzzel belum terpasang / env belum di-switch | Rebuild `#mainFlake`; `env-switch heroic` lagi lalu `env-gui` / Mod+Space |
| `rustc` tidak ada | Eval shell gagal | `nix develop ~/NixConfig#rust-env` — perbaiki error |
| direnv "Falling back" | Eval gagal | Perbaiki flake; `direnv reload` |
| `NewRust` dan `Rust_ENV` keduanya ada | Migrasi setengah | Pindahkan isi; hapus folder lama |
| Build sangat lama | Kurang substituter | Trust cachix (opsional) |

Log build: `nix log <drv-dari-pesan-error>`

---

## Referensi perintah (salin-tempel)

```bash
# --- Sistem ---
sudo nixos-rebuild switch --flake ~/NixConfig#mainFlake
sudo nixos-rebuild build   --flake ~/NixConfig#mainFlake
home-manager switch --flake ~/NixConfig#home@niri
nix flake check ~/NixConfig
nix flake show ~/NixConfig

# --- Update input (dari root flake, bukan folder env) ---
cd ~/NixConfig && nix flake update
cd ~/NixConfig && nix flake update nixpkgs

# --- env-switch (bash interaktif) ---
env-switch {rust-env|heroic|all|off|status|list}
env-gui

# --- direnv ---
cd ~/Rust_ENV && direnv allow && direnv reload
cd ~/Rust_ENV && direnv exec . rustc --version

# --- Tanpa env-switch / direnv ---
nix develop ~/NixConfig#rust-env --command bash
nix develop ~/NixConfig#heroic --command bash
nix develop ~/NixConfig#all --command bash
```

---

## Pertanyaan dari setup ini (jawaban singkat)

**Terminal baru otomatis dapat env dev?**  
Tidak. Jalankan `env-switch` lagi, `env-gui`, atau `cd` ke folder kerja.

**`mainFlake` tanpa `--flake`?**  
Tidak cukup. Pakai selalu: `--flake ~/NixConfig#mainFlake`.

**`rust-env` vs `rust-web`?**  
Sama; `rust-web` hanya alias.

**Heroic vs Steam di desktop?**  
Steam/program di OS dari NixOS; `env-switch heroic` / folder `Heroic` untuk tooling di terminal.

**Cara update environment / nixpkgs?**  
`cd ~/NixConfig && nix flake update`, lalu rebuild `#mainFlake` untuk OS/HM. direnv dan `env-switch` membaca lock baru otomatis; tidak ada update di folder `~/Rust_ENV`.

**Dulu `gitignoreSource` membuat cache direnv awet?**  
Bukan itu — `src` tidak pernah dipakai `mkShell`. Yang bekerja: flake lama ada di repo git (hanya `flake.nix`/`flake.lock` ter-track) dan nix-direnv hanya invalidasi saat file terpantau berubah.

**Gabung rust + heroic tanpa `all`?**  
Tidak dengan dua kali switch berurutan; pakai **`env-switch all`**.

**Di mana config lama `~/.config/nix-config`?**  
Sudah tidak dipakai — lihat `MIGRATED.md` di folder itu.

---

**Ringkas:** rebuild dengan **`--flake ~/NixConfig#mainFlake`** untuk OS + desktop; **`env-switch`** untuk satu terminal tanpa `cd`; **`cd ~/Rust_ENV` / `~/Heroic`** bila Anda kerja di folder itu.
