{ config, lib, ... }:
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
  '';
}
