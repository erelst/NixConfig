{ config, lib, pkgs, ... }:
let
  nixConfigFlake = "${config.home.homeDirectory}/NixConfig";
  bootstrap = builtins.readFile ../../scripts/bootstrap-workspace-envs.sh;
  switchSh = builtins.readFile ../../scripts/env-switch.sh;
in
{
  home.file.".local/bin/env-switch.sh" = {
    text = switchSh;
    executable = true;
  };
  home.file.".local/bin/env-switch-gui.sh" = {
    source = ../../scripts/env-switch-gui.sh;
    executable = true;
  };
  # ponytail: jalankan fuzzel asli (path Nix), bukan diri sendiri dari PATH
  # ~/.local/bin/fuzzel menimpa ~/.nix-profile/bin/fuzzel karena ~/.local/bin lebih dulu di PATH niri
  home.file.".local/bin/fuzzel" = {
    text = ''
      #!/usr/bin/env bash
      state="''${XDG_STATE_HOME:-$HOME/.local/state}/nix-env-switch"
      [[ -f "$state/xdg-data-dirs" ]] && export XDG_DATA_DIRS="$(cat "$state/xdg-data-dirs")"
      exec ${pkgs.fuzzel}/bin/fuzzel "$@"
    '';
    executable = true;
  };

  home.sessionVariables.NIXCONFIG_FLAKE = nixConfigFlake;

  home.activation.bootstrapWorkspaceEnvs = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    export HOME="${config.home.homeDirectory}"
    export NIXCONFIG_FLAKE="${nixConfigFlake}"
    ${bootstrap}
  '';

  programs.bash.shellAliases = {
    env = "env-switch";
    "env-off" = "env-switch off";
    "env-gui" = "env-switch-gui";
  };

  programs.bash.initExtra = lib.mkOrder 1200 ''
    env-switch() { source "$HOME/.local/bin/env-switch.sh" "$@"; }
    env-switch-gui() { source "$HOME/.local/bin/env-switch-gui.sh"; }
    if [[ -z "''${NIX_ENV_SWITCH_RESTORED:-}" ]]; then
      source "''${HOME}/.local/bin/env-switch.sh" __restore__ 2>/dev/null || true
      export NIX_ENV_SWITCH_RESTORED=1
    fi
  '';
}
