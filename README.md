# NixConfig

Satu flake untuk NixOS, Home Manager, dan dev shell direnv (`NewRust`, `heroic`).

**Panduan:** [USER-MANUAL.md](./USER-MANUAL.md) · [DEV-MANUAL.md](./DEV-MANUAL.md)

## Struktur singkat

- `hosts/linux/` — NixOS (`#linux`, alias `#mainFlake`)
- `home/erel/niri.nix` — Home Manager `#home@niri`
- `packages.nix` — hybrid unstable (sistem) + stable (user)
- `shells/` — dev shell (`rust-env`, `heroic`, `all`)
- `env-switch` / `env-gui` — muat shell tanpa `cd` (per terminal)

## Perintah cepat

```bash
sudo nixos-rebuild switch --flake ~/NixConfig#mainFlake
home-manager switch --flake ~/NixConfig#home@niri
nix develop ~/NixConfig#rust-web
nix develop ~/NixConfig#heroic
nix flake check ~/NixConfig
```

## direnv

`~/NewRust/.envrc` dan `~/heroic/.envrc`:

```bash
use flake ~/NixConfig#rust-env   # atau #heroic
```

Sekali per mesin: `direnv allow`. Butuh Home Manager dari flake ini (direnv + nix-direnv). Detail prasyarat mesin baru ada di [USER-MANUAL.md §6](./USER-MANUAL.md).
