{ pkgs, pkgs-stable, ... }:

{
  # Diambil dari UNSTABLE (nixpkgs) - Rekomendasi: Driver, Hardware, Core Desktop
  systemPkgs = with pkgs; [
    vim
    git
    wget
    # Core Desktop & Audio
    niri
    pipewire
    wireplumber
    # Hardware & Graphics Tools
    brightnessctl
    intel-gpu-tools
    libva-utils
    mesa-demos
    vulkan-tools
    vulkan-loader
    gamemode
    dbus
  ];

  # Diambil dari STABLE (nixpkgs-stable) - Rekomendasi: Aplikasi GUI & CLI User
  userPkgs = with pkgs-stable; [
    # Terminal & Editor
    vscodium
    gedit
    # Browser & Media
    firefox
    tenacity
    yt-dlp
    ffmpeg
    # File Manager & Plugins
    xfce.thunar
    xfce.thunar-volman
    xfce.thunar-archive-plugin
    xfce.tumbler
    unar
    # Utilities
    pavucontrol
    easyeffects
    htop
    unimatrix
    aria2
    fastfetch
    # Gaming & Style
    heroic
    # Tambahan package manual
    swaybg
    swaylock
    # Tema & Mesin Render Gelap
    #gnome-themes-extra
    #adwaita-qt
    #adwaita-qt6
    glib # Untuk gsettings
    dconf
  ];
}