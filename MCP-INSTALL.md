# Panduan instalasi MCP untuk Jcode

Dokumen ini menjelaskan cara memasang **semua server MCP** yang dipakai di mesin Anda, dari prasyarat sampai verifikasi. Config aktif ada di **`~/.jcode/mcp.json`**; repo ini menyimpan **panduan** + **template** [`templates/mcp.json.example`](./templates/mcp.json.example).

**Hasil akhir yang Anda incar:** asisten bisa memanggil tool Kdenlive, Tenacity, Firefox, Linux, FFmpeg, NixOS, systemd, dan server pendukung lain lewat satu client Jcode — tanpa tebak path atau env setiap kali.

---

## Mulai: tiga langkah setelah instalasi

| Langkah | Perintah | Arti |
|---------|----------|------|
| 1 | Salin / sesuaikan config | `cp ~/NixConfig/templates/mcp.json.example ~/.jcode/mcp.json` lalu isi placeholder |
| 2 | Uji satu server | `jcode mcp test nixos` |
| 3 | Uji semua | Loop `jcode mcp list` + `jcode mcp test <nama>` |

Config **tidak** otomatis masuk dari `git pull` NixConfig. Anda mengedit `~/.jcode/mcp.json` secara eksplisit (atau symlink jika Anda suka).

---

## Prasyarat (sekali di mesin)

| Kebutuhan | Untuk apa |
|-----------|-----------|
| **Jcode** + perintah `jcode mcp` | Client MCP |
| `node` / `npx` | chrome-devtools, context7, sequential-thinking, agentation |
| `uv` | audacity-mcp, linux-mcp-server, mcp-nixos, nix-agent |
| `npm` (-g) | firefox-mcp, computer-use-linux |
| Paket OS dari NixConfig | `tenacity`, `kdenlive`, `firefox`, `ffmpeg`, `systemd` (devtools untuk build), Python sistem untuk ffmpeg MCP |
| Repo **~/NixConfig** | Path `nix-agent` → `#mainFlake` / `#home@niri` |

Setelah `sudo nixos-rebuild switch --flake ~/NixConfig#mainFlake`, sebagian besar binary OS sudah ada; sisanya Anda pasang ke `~/.local/bin` atau `~/.local/share` seperti di bawah.

---

## Peta server (apa fungsinya)

### Domain produktivitas (sesi setup utama)

| Nama di `mcp.json` | Anda mendapatkan | Tool (perkiraan) |
|--------------------|------------------|------------------|
| `kdenlive` | Edit video lewat MLT/Melt | 36 |
| `tenacity` | Audio / Tenacity script pipe | 144 |
| `firefox` | Browser headless full preset | 51 |
| `linux-system` | Perintah & info sistem Linux | 23 |
| `linux-desktop` | Jendela, screenshot, desktop | 21 |
| `systemd` | Unit, service, journal | 8 |
| `ffmpeg` | FFmpeg skill full | 41 |
| `nixos` | Cari opsi & paket NixOS | 2 |
| `nix-agent` | Build / rebuild flake & HM | 7 |

### Pendukung coding & riset

| Nama | Fungsi singkat |
|------|----------------|
| `codegraph` | Graf kode (MCP via `codegraph serve --mcp`) |
| `codebase-memory-mcp` | Memori struktur codebase |
| `context7` | Dokumentasi library (perlu API key) |
| `sequential-thinking` | Rantai berpikir terstruktur |
| `chrome-devtools` | Chrome DevTools MCP |
| `agentation` | Agentation MCP server |

Angka tool bisa berubah saat upstream update; yang penting `jcode mcp test <nama>` sukses.

---

## Instalasi per server

Urutan di bawah **tidak** wajib linear; gunakan bagian yang Anda belum punya.

### Nix: `nixos` + `nix-agent`

**Manfaat:** cari opsi NixOS dan jalankan rebuild flake dari asisten.

```bash
uv tool install mcp-nixos
uv tool install nix-agent
```

Di `mcp.json` (sudah ada di template):

- `NIX_AGENT_FLAKE=/home/erel/NixConfig#mainFlake`
- `NIX_AGENT_HM_FLAKE=/home/erel/NixConfig#home@niri`

```bash
jcode mcp test nixos
jcode mcp test nix-agent
```

---

### Linux: `linux-system` + `linux-desktop` + `systemd`

**Manfaat:** kontrol sistem, desktop Wayland, dan systemd dari chat.

**linux-system**

```bash
uv tool install linux-mcp-server
```

**linux-desktop** (`computer-use-linux`)

```bash
npm install -g @avifen/computer-use-linux
```

Pastikan `~/.local/bin` di PATH (Home Manager biasanya sudah).

**systemd-mcp** (build ke binary lokal)

1. Clone / build repositori **systemd-mcp** (Rust, upstream yang Anda pakai saat setup pertama).
2. Build dengan `pkg-config` menemukan **systemd** (di NixOS):

```bash
export PKG_CONFIG_PATH="$(nix-build '<nixpkgs>' -A systemd.dev --no-out-link)/lib/pkgconfig"
# di dalam tree systemd-mcp:
cargo build --release
cp target/release/systemd-mcp ~/.local/bin/
```

```bash
jcode mcp test linux-system
jcode mcp test linux-desktop
jcode mcp test systemd
```

**Catatan niri:** tool accessibility (AT-SPI) untuk `linux-desktop` bisa terbatas tanpa stack GNOME; window/screenshot tetap berguna.

---

### Firefox: `firefox`

**Manfaat:** otomasi browser headless dengan preset tool lengkap.

```bash
npm install -g @mozilla/firefox-mcp
```

Config penting di `mcp.json`:

- `--headless`, `--toolPreset all`
- `MOZ_REMOTE_ALLOW_SYSTEM_ACCESS=1` (Wayland / remote sistem)

```bash
jcode mcp test firefox
```

---

### FFmpeg: `ffmpeg`

**Manfaat:** skill FFmpeg full (bukan subset minimal).

1. Clone skill ke share lokal:

```bash
git clone https://github.com/kajisho5/ffmpeg-skill.git ~/.local/share/ffmpeg-skill
```

2. Config memakai Python **dari sistem NixOS** + env full:

```json
"command": "/run/current-system/sw/bin/python3",
"args": ["/home/erel/.local/share/ffmpeg-skill/mcp/server.py"],
"env": { "FFMPEG_SKILL_MCP_FULL": "1" }
```

```bash
jcode mcp test ffmpeg
```

---

### Kdenlive: `kdenlive`

**Manfaat:** editing video via MCP + MLT.

1. Unduh / ekstrak **kdenlive-mcp** (release linux x64) ke:
   `~/.local/share/kdenlive-mcp/kdenlive-mcp-1.0.1-linux-x64/`
2. Buat workspace & state:

```bash
mkdir -p ~/kdenlive-workspace ~/.local/share/kdenlive-mcp/state
```

3. **`MELT_PATH` wajib** menunjuk `melt` dengan Qt (bukan melt default tanpa Qt):

```bash
# contoh: cari melt dari paket mlt yang dipakai Kdenlive
which melt
# atau
nix path-info -r $(nix-build '<nixpkgs>' -A mlt --no-out-link) | grep bin/melt
```

Salin path penuh ke `env.MELT_PATH` di `mcp.json`. **Path ini berubah setelah rebuild/nix store GC** — update jika `jcode mcp test kdenlive` gagal.

```bash
~/.local/share/kdenlive-mcp/kdenlive-mcp-1.0.1-linux-x64/kdenlive-mcp --doctor
jcode mcp test kdenlive
```

`--doctor` harus lulus sebelum MCP stabil.

---

### Tenacity: `tenacity`

**Manfaat:** kontrol Tenacity lewat script pipe (kompatibel audacity-mcp).

**1. Pasang server MCP**

```bash
uv tool install audacity-mcp-server
```

**2. Aktifkan modul pipe di Tenacity**

- Salin `mod-script-pipe.so` dari paket Tenacity ke `~/.config/tenacity/modules/`.
- Di `~/.config/tenacity/tenacity.cfg`:
  - `[mod-script-pipe]`: `mod-script-pipe=1` dan path `.so` yang benar.
  - `[ModuleDateTime]`: tanggal harus **cocok dengan mtime** modul (Tenacity menolak modul salah tanggal).

**3. Direktori pipe stabil untuk MCP**

```bash
mkdir -p ~/.local/share/tenacity-mcp/pipe
cd ~/.local/share/tenacity-mcp/pipe
# setelah Tenacity berjalan, FIFO muncul di /tmp/tenacity_script_pipe.*
# buat symlink dengan nama audacity_script_pipe.* mengarah ke FIFO tersebut
```

Set `AUDACITY_PIPE_DIR` ke folder itu (lihat template).

**4. Urutan operasi harian**

1. **Jalankan Tenacity** dulu (FIFO hanya hidup saat app berjalan).
2. Pastikan symlink pipe mengarah ke `/tmp/tenacity_script_pipe.to.1000` (dan `.from`).
3. `jcode mcp test tenacity`

Tanpa Tenacity aktif, server MCP **gagal** — itu normal, bukan bug Jcode.

---

## Server pendukung (instalasi ringkas)

| Server | Cara pasang |
|--------|-------------|
| `sequential-thinking` | Hanya `npx` (tanpa install permanen) |
| `context7` | `npx` + set `CONTEXT7_API_KEY` di mcp.json |
| `chrome-devtools` | `npx chrome-devtools-mcp@latest` |
| `agentation` | `npx agentation-mcp@latest server` |
| `codebase-memory-mcp` | Binary di `~/.local/bin/codebase-memory-mcp` (sesuai rilis upstream Anda) |
| `codegraph` | Pasang CLI `codegraph` di PATH, args `serve --mcp` |

**Keamanan:** jangan commit API key ke git. Simpan key di `~/.jcode/mcp.json` atau variable lingkungan yang direferensikan config.

---

## Pasang config Jcode

```bash
mkdir -p ~/.jcode
cp ~/NixConfig/templates/mcp.json.example ~/.jcode/mcp.json
${EDITOR:-nano} ~/.jcode/mcp.json
```

Ganti minimal:

- `<CONTEXT7_API_KEY>`
- `<NIX_STORE>/bin/melt` → path melt Qt Anda
- Path user jika bukan `erel`

Restart sesi Jcode atau reload MCP agar config terbaca.

---

## Verifikasi

```bash
jcode mcp list
jcode mcp test kdenlive
jcode mcp test tenacity
jcode mcp test firefox
jcode mcp test ffmpeg
jcode mcp test linux-system
jcode mcp test linux-desktop
jcode mcp test systemd
jcode mcp test nixos
jcode mcp test nix-agent
```

Uji server pendukung sesuai kebutuhan Anda.

---

## Kalau gagal (symptom → perbaikan)

| Gejala | Penyebab umum | Perbaikan |
|--------|----------------|-----------|
| Kdenlive doctor gagal / qtblend | `MELT_PATH` salah atau tanpa Qt | Set path melt dari nix store mlt; tes `--doctor` |
| Tenacity MCP tidak respon | Tenacity belum jalan atau FIFO hilang | Buka Tenacity; perbaiki symlink di `AUDACITY_PIPE_DIR` |
| `mod-script-pipe` gagal load | ModuleDateTime / path .so | Sesuaikan cfg + salin ulang .so |
| Firefox MCP error Wayland | Remote access | Pastikan `MOZ_REMOTE_ALLOW_SYSTEM_ACCESS=1` |
| ffmpeg MCP import error | Repo skill belum ada | Clone ke `~/.local/share/ffmpeg-skill` |
| nix-agent path salah | Flake pindah | Update ke `/home/erel/NixConfig#mainFlake` |
| `jcode mcp test` hang | Binary tidak di PATH | Cek `command` di mcp.json |
| Setelah `nixos-rebuild` | Store path berubah | Update `MELT_PATH`; tes ulang kdenlive |

---

## Pemeliharaan

- **Setelah rebuild NixOS:** jalankan ulang `jcode mcp test` untuk `kdenlive` dan `ffmpeg`.
- **Tenacity:** mulai app sebelum sesi editing audio MCP.
- **Template vs live:** perbarui `templates/mcp.json.example` di git bila Anda menambah server; `~/.jcode/mcp.json` tetap milik user.

---

## Tautan di repo ini

| File | Isi |
|------|-----|
| [MCP-INSTALL.md](./MCP-INSTALL.md) | Dokumen ini |
| [templates/mcp.json.example](./templates/mcp.json.example) | Config contoh tanpa rahasia |
| [USER-MANUAL.md](./USER-MANUAL.md) | NixOS, env-switch, direnv |
| [DEV-MANUAL.md](./DEV-MANUAL.md) | Ubah flake & dev shell |

**Ringkas:** pasang binary ke `~/.local/bin` / `~/.local/share`, isi `~/.jcode/mcp.json` dari template, pastikan **Tenacity jalan** dan **MELT_PATH benar**, lalu `jcode mcp test` sampai hijau.
