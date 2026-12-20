{ pkgs, pkgs-stable, ... }:

{
  # Diambil dari UNSTABLE (nixpkgs) - Rekomendasi: Driver, Hardware, Core Desktop
  systemPkgs = with pkgs; [
  cargo-ndk
  bun
flyctl
docker
unzip
  gh
  python3 python3Packages.pip python3Packages.virtualenv
  gcc
xvfb
uv
    vim
    git
    wget
    # --- Build deps untuk Tauri v2 (Rust/WASM desktop app) ---
    # Wajib agar `cargo build` di src-tauri/ menemukan header GTK/WebKit.
    pkg-config
    gtk3              # gtk+-3.0.pc, gdk-3.0.pc, gdk-pixbuf-2.0.pc
    glib              # gobject-2.0.pc, glib-2.0.pc
    libsoup_3         # libsoup-3.0.pc
    webkitgtk_4_1     # webkit2gtk-4.1.pc, javascriptcoregtk-4.1.pc (Tauri v2 butuh abi 4.1)
    pango             # pango.pc
    cairo             # cairo.pc
    gdk-pixbuf        # gdk-pixbuf-2.0.pc
    at-spi2-core      # atspi-2 / dbus untuk a11y
    # Hardware & Graphics Tools
    brightnessctl
    intel-gpu-tools
    libva-utils
    mesa-demos
    vulkan-tools
    vulkan-loader
    gamemode
    dbus
    xrandr
    lndir
    umu-launcher
    #dwarfs
    # Video Editors (di unstable agar glibc/mesa cocok dengan /run/opengl-driver)
    kdePackages.kdenlive
    shotcut
    mlt # menyediakan binary `melt` untuk shotcut-mcp
    #Python Packages For Kdenlive req
    (python3.withPackages (ps: with ps; [
     pillow
     fonttools
     numpy
   ]))
  ];

  # Diambil dari STABLE (nixpkgs-stable) - Rekomendasi: Aplikasi GUI & CLI User
  userPkgs = with pkgs-stable; [
scrcpy
android-tools
gallery-dl
chromium
gearlever
    # For Private Network
    cloudflare-warp
    # Terminal & Editor
    vscodium
    gedit
    # Browser & Media
    firefox
    google-chrome
    tenacity
    yt-dlp
    ffmpeg
    # File Manager & Plugins
    thunar
    thunar-volman
    thunar-archive-plugin
    tumbler
    unar
    # Utilities
    pavucontrol
    easyeffects
    htop
    unimatrix
    aria2
    fastfetch
    # Gaming & Style
    #heroic
    # Tambahan package manual
    swaybg
    swaylock
    # Tema & Mesin Render Gelap
    #gnome-themes-extra
    #adwaita-qt
    #adwaita-qt6
    glib # Untuk gsettings
    dconf
    sunshine
    nodejs
  ];
}
