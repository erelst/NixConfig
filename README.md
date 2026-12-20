# NixConfig

Satu flake untuk NixOS, Home Manager, dan dev shell direnv.

## Struktur

- `hosts/linux/` — konfigurasi mesin (`linux`, alias `mainFlake`)
- `home/erel/niri.nix` — Home Manager (niri, waybar, dll.)
- `packages.nix` — paket sistem (unstable) dan user (stable)
- `shells/rust-web.nix` — lingkungan `~/NewRust`
- `shells/heroic.nix` — lingkungan `~/heroic`

## Perintah

```bash
sudo nixos-rebuild switch --flake ~/NixConfig#mainFlake
home-manager switch --flake ~/NixConfig#home@niri
nix develop ~/NixConfig#rust-web
nix develop ~/NixConfig#heroic
nix flake check ~/NixConfig
```

Alias di shell: `nix-switch`, `home-switch`, `reb`, `ncgd`.

## direnv

- `~/NewRust/.envrc` → `#rust-web`
- `~/heroic/.envrc` → `#heroic`

`/etc/nixos` masih konfigurasi channel lama. Rebuild flake eksplisit dari `~/NixConfig` (disarankan) sampai Anda memutuskan cutover penuh.
