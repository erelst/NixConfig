# Dev shell untuk ~/Heroic (Wayland gaming tools).
{ pkgs, umu, system }:
let
  gamingLibs = with pkgs; [
    libX11
    libXcursor
    libXinerama
    libXi
    vulkan-loader
    libGL
    libpulseaudio
    libglvnd
    stdenv.cc.cc.lib
    glib
    libgudev
    libusb1
  ];
in
pkgs.mkShell {
  buildInputs = with pkgs; [
    heroic
    xwayland-satellite
    umu.packages.${system}.default
    protonup-qt
    xrandr
    steam-run
    gamescope
    gamemode
    mangohud
    vulkan-tools
  ];

  shellHook = ''
    _heroic_launcher=$(command -v heroic 2>/dev/null || true)
    if [[ -n "$_heroic_launcher" ]]; then
      heroic() {
        env -u DIRENV_DIR -u DIRENV_DIFF -u DIRENV_WATCHES -u DIRENV_FILE -u DIRENV_EXPORTED_PATH           "$_heroic_launcher" "$@"
      }
    fi
    export SDL_VIDEODRIVER=wayland
    export _JAVA_AWT_WM_NONREPARENTING=1
    export QT_QPA_PLATFORM=wayland
    export CLUTTER_BACKEND=wayland
    export NIXOS_OZONE_WL=1
    export PRESSURE_VESSEL_FILESYSTEMS_RW="/run/opengl-driver/lib:/run/opengl-driver-32/lib"
    export STEAM_RUNTIME_USE_EXTERN_LDCONFIG=1
    export NIX_LD_LIBRARY_PATH="${pkgs.lib.makeLibraryPath gamingLibs}"
    echo "Wayland gaming shell aktif"
  '';
}
