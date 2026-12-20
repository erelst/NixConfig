# Panduan lengkap NixConfig

Dokumen ini menjelaskan **semua** yang perlu Anda ketahui tentang repositori `~/NixConfig`: apa fungsinya, bagaimana bagian-bagiannya saling terkait, cara memakai di mesin ini, dan apa yang harus dilakukan di **mesin baru** agar `direnv` di `~/NewRust` dan `~/heroic` berjalan tanpa tebak-tebakan.

Asumsi pembaca: Anda memakai NixOS, user `erel`, desktop **niri** (Wayland), dan ingin satu repo sebagai sumber kebenaran untuk sistem + Home Manager + lingkungan pengembangan.

---

## 1. Apa yang disatukan di repo ini?

Sebelum refactor, konfigurasi tersebar:

| Lokasi lama | Isi |
|-------------|-----|
| `~/NixConfig` | Flake NixOS + HM (monolitik di `flake.nix`) |
| `~/.config/nix-config` | Flake alternatif (`mainFlake`, `home@niri`) |
| `~/NewRust/flake.nix` | Dev shell Rust/Leptos/Tauri |
| `~/heroic/flake.nix` | Dev shell gaming Wayland |

**Sekarang:** hanya `~/NixConfig` yang mengurus semuanya. Folder kerja `~/NewRust` dan `~/heroic` **tidak punya flake sendiri** lagi (disimpan di `.flake-archive/` jika perlu referensi). Mereka hanya memuat `.envrc` yang menunjuk ke dev shell di `NixConfig`.

Logika hybrid tetap: **paket sistem** banyak dari `nixpkgs` unstable, **paket user/GUI** dari `nixpkgs-stable` (26.05), didefinisikan di `packages.nix`.

---

## 2. Peta mental (alur data)

```mermaid
flowchart TB
  subgraph repo ["~/NixConfig"]
    F[flake.nix]
    H[hosts/linux/]
    HM[home/erel/niri.nix]
    P[packages.nix]
    RW[shells/rust-web.nix]
    HE[shells/heroic.nix]
  end

  F --> H
  F --> HM
  F --> P
  F --> RW
  F --> HE

  H -->|"nixos-rebuild #linux / #mainFlake"| OS[NixOS]
  HM -->|"HM di dalam rebuild atau #home@niri"| USER[Home erel]
  P --> OS
  P --> USER

  subgraph work ["Folder kerja"]
    NR[~/NewRust .envrc]
    HR[~/heroic .envrc]
  end

  NR -->|"direnv: #rust-web"| RW
  HR -->|"direnv: #heroic"| HE

  USER -->|"programs.direnv + nix-direnv"| NR
  USER --> HR
```

**Intinya:** OS dan profil user dipasang lewat flake; shell proyek dipasang otomatis saat Anda `cd` ke folder yang punya `.envrc` yang sudah di-`allow`.

---

## 3. Struktur folder di repo

```text
~/NixConfig/
  flake.nix              # Inputs + semua output (tipis, tanpa raksasa inline)
  flake.lock             # Versi pin input (nixpkgs, home-manager, umu, …)
  packages.nix           # systemPkgs (unstable) + userPkgs (stable)
  hosts/linux/
    default.nix            # Modul NixOS (boot, jaringan, pipewire, steam, …)
    hardware-configuration.nix
  home/erel/
    niri.nix               # Home Manager: niri, waybar, kitty, direnv, alias rebuild
  shells/
    rust-web.nix           # Dev shell untuk ~/NewRust
    heroic.nix             # Dev shell untuk ~/heroic
  README.md              # Cheat sheet singkat
  USER-MANUAL.md         # Dokumen ini
```

---

## 4. Output flake (nama dan artinya)

| Output | Nama | Kapan dipakai |
|--------|------|----------------|
| `nixosConfigurations` | `linux` | Host resmi; hostname sistem = `linux`. |
| `nixosConfigurations` | `mainFlake` | **Alias** ke konfigurasi yang sama dengan `linux` (kompatibilitas MCP `nix-agent`, kebiasaan lama `nix-config`). |
| `homeConfigurations` | `home@niri` | Home Manager **tanpa** rebuild NixOS penuh (hanya profil user). |
| `devShells.x86_64-linux` | `rust-web` | Lingkungan Rust/Leptos/Tauri/Android tooling untuk `~/NewRust`. |
| `devShells.x86_64-linux` | `heroic` | Alat gaming Wayland (Heroic, umu, gamescope, …) untuk `~/heroic`. |
| `devShells.x86_64-linux` | `default` | Sama dengan `rust-web`. |

Perintah evaluasi berguna:

```bash
nix flake show ~/NixConfig
nix flake check ~/NixConfig
```

`flake check` memastikan NixOS, home, dan dev shell bisa dievaluasi (bukan jaminan `switch` tanpa error di hardware lain).

---

## 5. Cara memasang atau memperbarui sistem

### 5.1 Rebuild NixOS + Home Manager sekaligus (disarankan)

```bash
sudo nixos-rebuild switch --flake ~/NixConfig#mainFlake
```

Ini memuat `hosts/linux/*`, memasang paket sistem dari `packages.nix` (`systemPkgs`), dan menerapkan Home Manager untuk user `erel` (`home/erel/niri.nix` + `userPkgs`).

**Alias** (setelah HM aktif, dari bash interaktif):

- `reb` — rebuild cepat (sama, dengan `sudo`)
- `ncgd` — `nix-collect-garbage --delete-old` lalu rebuild
- `nix-switch` — alias di level sistem (di `hosts/linux/default.nix`)

### 5.2 Hanya Home Manager

Berguna jika Anda hanya mengubah waybar, niri, kitty, direnv, dll. tanpa menyentuh kernel atau servis sistem:

```bash
home-manager switch --flake ~/NixConfig#home@niri
```

Alias: `home-switch`.

**Catatan:** `home-manager` harus ada di `PATH`. Setelah rebuild flake penuh, biasanya sudah terpasang lewat profil user. Jika belum, pakai `nix run home-manager -- switch --flake …` sekali.

### 5.3 `/etc/nixos` vs `~/NixConfig`

Di mesin ini, `/etc/nixos` bisa masih menunjuk ke salinan **channel lama** (bukan flake modular ini). Yang mengendalikan konfigurasi aktif dari repo adalah perintah **eksplisit** `--flake ~/NixConfig#…`, bukan sekadar mengedit `/etc/nixos/configuration.nix` kecuali Anda sengaja membuat symlink atau `flake.nix` di sana.

**Disarankan:** tetap rebuild dari `~/NixConfig` sampai Anda sengaja melakukan cutover penuh.

---

## 6. direnv: apa yang terjadi saat membuka `~/NewRust` atau `~/heroic`?

### 6.1 Jawaban singkat untuk “mesin baru, langsung masuk direnv?”

**Ya, asalkan prasyarat di bawah sudah terpenuhi.** Alurnya:

1. Anda membuka terminal (bash dengan hook direnv dari Home Manager).
2. `cd ~/NewRust` atau `cd ~/heroic`.
3. direnv membaca `.envrc` dan menjalankan `use flake ~/NixConfig#rust-web` atau `#heroic`.
4. **nix-direnv** mengevaluasi dev shell dari flake (bisa unduh/cache dari substituter; pertama kali bisa beberapa menit).
5. Variabel lingkungan dan `PATH` di-set; untuk `rust-web`, `shellHook` bisa menginisialisasi **rustup lokal** di `~/NewRust/.rustup` dan `~/NewRust/.cargo` jika belum ada.

Tanpa prasyarat, direnv **gagal** atau **fallback** ke lingkungan lama (pesan “Falling back to previous environment”).

### 6.2 Prasyarat wajib (checklist mesin baru)

| # | Prasyarat | Cara memenuhi |
|---|-----------|----------------|
| 1 | Nix dengan flakes | `nix.settings.experimental-features` sudah di modul sistem; atau set manual. |
| 2 | Repo `NixConfig` ada di `~/NixConfig` | `git clone git@github.com:erelst/NixConfig.git ~/NixConfig` lalu checkout branch yang dipakai (`master` setelah merge). |
| 3 | User `erel` (atau sesuaikan path) | `.envrc` memakai `~/NixConfig#…` (home directory Anda). |
| 4 | Home Manager sudah pernah di-`switch` dari flake ini | Agar `programs.direnv` + `nix-direnv` + integrasi bash aktif. |
| 5 | File `.envrc` di folder kerja | Isi ada di bagian 6.4; sekali per mesin: `direnv allow`. |
| 6 | Folder kerja ada | `~/NewRust` (proyek Rust) dan/atau `~/heroic` (gaming dev). |
| 7 | Untuk Rust + Android | SDK di `~/Android/Sdk` dan NDK versi yang cocok dengan `shells/rust-web.nix` (`29.0.13846066` saat dokumen ini ditulis). |

Setelah **satu kali** `sudo nixos-rebuild switch --flake ~/NixConfig#mainFlake` dan `direnv allow` di kedua folder, membuka terminal dan `cd` ke sana **cukup** untuk masuk shell (tidak perlu `nix develop` manual setiap hari).

### 6.3 Perilaku pertama kali vs berikutnya

- **Pertama kali** `cd` setelah perubahan flake: nix-direnv bisa rebuild profile (lama, terutama `rust-web`).
- **Berikutnya:** cache di `~/NewRust/.direnv/` (atau sejenis) mempercepat load.
- **Rustup:** toolchain disimpan di **`$PWD/.rustup`** relatif ke `~/NewRust`, bukan global `~/.rustup`, agar beberapa tree bisa punya toolchain sendiri. Pertama kali shell memasang `stable` + target `wasm32-unknown-unknown` dan `x86_64-pc-windows-msvc` otomatis.

### 6.4 Isi `.envrc` (salin jika folder baru)

**`~/NewRust/.envrc`:**

```bash
use flake ~/NixConfig#rust-web
```

**`~/heroic/.envrc`:**

```bash
use flake ~/NixConfig#heroic
```

Setelah membuat atau mengubah `.envrc`:

```bash
cd ~/NewRust && direnv allow
cd ~/heroic && direnv allow
```

### 6.5 Verifikasi cepat

```bash
cd ~/NewRust && direnv exec . rustc --version
cd ~/heroic && direnv exec . bash -lc 'echo SDL=$SDL_VIDEODRIVER'
```

Harapan: versi `rustc` muncul; untuk heroic, `SDL=wayland`.

Tanpa direnv (debug):

```bash
nix develop ~/NixConfig#rust-web --command rustc --version
nix develop ~/NixConfig#heroic --command bash -lc 'echo ok'
```

---

## 7. Dev shell `rust-web` (detail)

**Tujuan:** mendukung Rust web (Leptos, trunk, cargo-leptos), Tauri, WASM, Playwright, dan build Android dengan path yang sudah dipakai di mesin Anda.

**Desain penting:**

- **`trunk` dan `cargo-leptos`** diambil dari **`pkgs-stable`** agar tidak memicu build Rust panjang/gagal di unstable.
- **`allowUnfree`** di import `nixpkgs` unstable (Chrome, Steam-run, dll.).
- Handler **`problems.handlers.posthog.broken = ignore`** karena rantai dependensi unstable menolak paket broken (dulu memblokir `aider-chat-full`; paket itu sengaja tidak dimasukkan ke shell).
- **`antigravity-ide-fhs`** (bukan nama lama `antigravity-fhs`).
- **`LD_LIBRARY_PATH` / `NIX_LDFLAGS`:** wayland, EGL, `/run/opengl-driver/lib` untuk binary yang dlopen di NixOS.
- **Playwright:** browser dari store Nix, variabel `PLAYWRIGHT_*` di-set di `shellHook`.

Proyek di **subfolder** `~/NewRust/*` tetap memakai environment induk selama Anda berada di tree yang ter-cover direnv (biasanya `.envrc` hanya di root `NewRust`; untuk proyek dalam subfolder, direnv bisa diwariskan jika tidak ada `.envrc` lain yang menghentikan pencarian. Default direnv: parent `.envrc` berlaku untuk subdirektori kecuali ada `.envrc` baru).

---

## 8. Dev shell `heroic` (detail)

**Tujuan:** menjalankan dan debug game launcher (Heroic, umu, gamescope, mangohud) dengan env Wayland/Pressure Vessel yang umum dibutuhkan di NixOS.

**Bukan** pengganti konfigurasi Steam di sistem: `programs.steam` dan paket terkait tetap di **`hosts/linux/default.nix`** + `packages.nix`. Shell `heroic` hanya konsentrasi alat di terminal saat Anda bekerja di folder itu.

Input flake **`umu`** dipakai hanya untuk shell ini (launcher Wine/Proton resmi).

---

## 9. `packages.nix` (hybrid)

- **`systemPkgs`:** dari `pkgs` unstable (contoh: kdenlive, docker, gtk dev libs untuk build Tauri di sistem).
- **`userPkgs`:** dari `pkgs-stable` (browser, tenacity, thunar, cloudflare-warp, dll.).

Saat menambah aplikasi GUI yang Anda inginkan stabil, utamakan **`userPkgs`**. Saat menambah toolchain build yang harus selaras dengan kernel/mesa host, pertimbangkan **`systemPkgs`**.

---

## 10. Integrasi tooling (Jcode / nix-agent)

Di `~/.jcode/mcp.json`, server `nix-agent` memakai:

- `NIX_AGENT_FLAKE=/home/erel/NixConfig#mainFlake`
- `NIX_AGENT_HM_FLAKE=/home/erel/NixConfig#home@niri`

Path absolut ke repo disengaja agar MCP tidak bergantung pada shell login. Jika repo dipindah, update env tersebut.

---

## 11. Yang sudah didepresiasi

| Lokasi | Status |
|--------|--------|
| `~/.config/nix-config` | Baca `MIGRATED.md`; jangan edit sebagai sumber kebenaran. |
| `~/NewRust/flake.nix` | Di `.flake-archive/`. |
| `~/heroic/flake.nix` | Di `.flake-archive/`. |
| `~/RustWebEnv`, `~/Environment/Rust` | Tidak digabung; abaikan kecuali Anda masih memakai secara manual. |

---

## 12. Mesin baru: urutan langkah lengkap (dari nol)

1. Pasang NixOS (atau Nix + HM di distro lain jika Anda porting; dokumen ini ditulis untuk NixOS + HM).
2. Clone: `git clone git@github.com:erelst/NixConfig.git ~/NixConfig`.
3. Sesuaikan `hosts/linux/hardware-configuration.nix` jika hardware beda (generate dari instalasi NixOS atau salin dari mesin lama).
4. Rebuild: `sudo nixos-rebuild switch --flake ~/NixConfig#mainFlake`.
5. Restore atau buat `~/NewRust` dan `~/heroic` dengan `.envrc` seperti bagian 6.4.
6. `direnv allow` di kedua folder.
7. (Opsional) Restore `~/Android/Sdk`, data proyek, dan git remote proyek Anda.
8. `cd ~/NewRust` dan mulai coding; `cd ~/heroic` untuk sesi gaming dev.

Jika **username bukan `erel`**, ganti `vars.user` di `flake.nix`, path di `home/erel/` (atau refactor ke `home/<user>/`), dan path di MCP/nix-agent.

---

## 13. Pemecahan masalah

| Gejala | Penyebab umum | Tindakan |
|--------|----------------|----------|
| direnv: “Evaluating devShell failed” | Eval flake gagal (unfree, broken package, build gagal) | Jalankan `nix develop ~/NixConfig#rust-web` dan baca traceback; periksa `shells/rust-web.nix` dan `flake.nix` config. |
| `rustc: command not found` setelah gagal eval | Fallback environment kosong | Perbaiki eval; `direnv reload`; pastikan `nix develop` sukses dulu. |
| Build `trunk` dari sumber sangat lama / gagal | trunk dari unstable | Pastikan commit terbaru memakai `pkgs-stable.trunk` (sudah di repo refactor). |
| posthog / broken package | Rantai dependensi unstable | Handler `posthog.broken` di `flake.nix`; hindari paket yang menarik dependensi broken. |
| Path flake tidak ditemukan | `~/NixConfig` belum di-clone | Clone repo ke home. |
| direnv tidak jalan sama sekali | Hook bash belum aktif | `home-manager switch` atau login shell baru; `programs.direnv.enable = true`. |
| Steam/game di OS, bukan di shell | Normal | Gaming sistem lewat modul NixOS; shell heroic hanya untuk dev. |

Log build Nix:

```bash
nix log <path-drv-dari-pesan-error>
```

---

## 14. Kontribusi dan git

- Branch kerja refactor: `refactor/modular-flakes` (gabung ke `master` setelah review).
- Jangan commit artefak lokal: `.direnv/`, `.rustup/`, `.cargo/` di dalam `NixConfig` (bukan bagian repo).
- Setelah mengubah input: `nix flake lock --update-input <nama>` bila perlu, lalu `nix flake check`.

---

## 15. Ringkasan satu kalimat

**`~/NixConfig` memegang sistem, user, dan dev shell; `~/NewRust` dan `~/heroic` hanya pintu masuk direnv ke shell itu, setelah HM dan `direnv allow` sekali, setiap `cd` di terminal memuat lingkungan yang sama di mesin manapun asalkan repo dan prasyarat Android/SDK terpenuhi.**
