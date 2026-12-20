# NixConfig

**Satu repo** untuk memperbarui NixOS + niri, memuat toolchain Rust/Leptos/Tauri, dan alat gaming Wayland — tanpa flake terpisah di setiap folder proyek.

| Anda butuh | Buka |
|------------|------|
| Panduan harian (rebuild, env-switch, direnv) | **[USER-MANUAL.md](./USER-MANUAL.md)** |
| Instalasi MCP untuk Jcode (Kdenlive, Tenacity, …) | **[MCP-INSTALL.md](./MCP-INSTALL.md)** |
| Menambah shell / mengubah flake | **[DEV-MANUAL.md](./DEV-MANUAL.md)** |

---

## Perintah yang paling sering dipakai

**Perbarui mesin (NixOS + Home Manager sekaligus):**

```bash
sudo nixos-rebuild switch --flake ~/NixConfig#mainFlake
```

**Muat toolchain di terminal ini (tanpa `cd` ke folder proyek):**

```bash
env-switch rust-env    # Rust / Leptos / Tauri
env-switch heroic      # alat gaming Wayland
env-switch all         # Rust + gaming dalam satu shell
env-switch off         # kembali ke shell biasa
env-gui                # pilih lewat fuzzel
```

Fungsi `env-switch` ada setelah rebuild HM di atas (bash interaktif).

**Muat lingkungan karena Anda sedang di folder kerja:**

```bash
cd ~/Rust_ENV   # direnv → #rust-env
cd ~/Heroic     # direnv → #heroic
```

---

## Isi repo (sekilas)

| Folder / file | Peran |
|---------------|--------|
| `hosts/linux/` | Konfigurasi NixOS (`#linux`, alias `#mainFlake`) |
| `home/erel/` | Waybar, niri, direnv, **env-switch** |
| `shells/` | Definisi lingkungan dev |
| `environments/registry.tsv` | Daftar nama untuk `env-switch` / GUI |
| `packages.nix` | Paket sistem (unstable) + aplikasi user (stable) |

---

## Cek cepat bahwa flake sehat

```bash
nix flake check ~/NixConfig
```

---

*Folder lama `~/NewRust` dan `~/heroic` diganti menjadi `~/Rust_ENV` dan `~/Heroic`. Bootstrap HM menangani migrasi setelah rebuild — detail di USER-MANUAL.*
