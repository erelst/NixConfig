# Dev shell untuk ~/Rust_ENV (Leptos, Tauri, WASM).
{ pkgs, pkgs-stable ? pkgs }:
let
  libraries = with pkgs; [
    openssl
    zlib
    glibc
    dbus
    gtk3
    webkitgtk_4_1
    librsvg
    libayatana-appindicator
    stdenv.cc.cc
    pkg-config
    clang
    gst_all_1.gst-plugins-base
    gst_all_1.gstreamer
    libsoup_3
    libappindicator
    icu
    fuse
    libdrm
    wayland
    libxkbcommon
    libglvnd
  ];

  runtimeLibs =
    "${pkgs.lib.makeLibraryPath (with pkgs; [ wayland libxkbcommon libglvnd ])}:/run/opengl-driver/lib";

  tools = with pkgs; [
    rustup
    pkgs-stable.trunk
    pkgs-stable.cargo-leptos
    cargo-tauri
    gemini-cli
    cargo-generate
    wasm-bindgen-cli
    nodejs
    ripgrep
    python3
    binaryen
    dart-sass
    antigravity-ide-fhs
    claude-code
    nasm
    playwright-driver.browsers
    google-chrome
    pnpm
    xvfb
    jdk17
    gradle
    steam-run
    glib
    llvm
    lld
    nsis
    wget
    file
    binutils
  ];
in
pkgs.mkShell {
  nativeBuildInputs = tools;
  buildInputs = libraries;

  shellHook = ''
    export LD_LIBRARY_PATH="${runtimeLibs}''${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
    export NIX_LDFLAGS="-rpath ${runtimeLibs} $NIX_LDFLAGS"

    export PLAYWRIGHT_BROWSERS_PATH=${pkgs.playwright-driver.browsers}
    export PLAYWRIGHT_SKIP_VALIDATE_HOST_REQUIREMENTS=true
    export PLAYWRIGHT_HOST_PLATFORM_OVERRIDE="ubuntu-24.04"

    export RUSTUP_HOME="$HOME/Rust_ENV/.rustup"
    export CARGO_HOME="$HOME/Rust_ENV/.cargo"

    if [ ! -d "$RUSTUP_HOME/toolchains" ]; then
      echo "Rustup: installing stable toolchain..."
      rustup toolchain install stable --profile default
      rustup default stable
      rustup target add wasm32-unknown-unknown x86_64-pc-windows-msvc
    fi

    TOOLCHAIN_NAME=$(ls "$RUSTUP_HOME/toolchains" 2>/dev/null | grep "^stable-" | head -n 1)
    if [ -n "$TOOLCHAIN_NAME" ]; then
      export PATH="$RUSTUP_HOME/toolchains/$TOOLCHAIN_NAME/bin:$CARGO_HOME/bin:$PATH"
    else
      export PATH="$CARGO_HOME/bin:$PATH"
    fi

    export CC_x86_64_pc_windows_msvc=clang-cl
    export CXX_x86_64_pc_windows_msvc=clang-cl
    export RA_WINRES_RC=llvm-rc

    export ANDROID_HOME="$HOME/Android/Sdk"
    export ANDROID_SDK_ROOT="$ANDROID_HOME"
    export NDK_HOME="$ANDROID_HOME/ndk/29.0.13846066"
    export JAVA_HOME="${pkgs.jdk17}/lib/openjdk"
    export GRADLE_HOME="${pkgs.gradle}/lib/gradle"
    export PATH="$PATH:$HOME/Rust_ENV/bin:$HOME/Rust_ENV/node_modules/.bin"
    export PATH="$PATH:$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools:$ANDROID_HOME/emulator"

    export PKG_CONFIG_PATH="${pkgs.openssl.dev}/lib/pkgconfig"
    export NIX_LD_LIBRARY_PATH="${pkgs.lib.makeLibraryPath libraries}"
    export NIX_LD="$(cat ${pkgs.stdenv.cc}/nix-support/dynamic-linker)"

    echo "Rust web dev shell ready"
    rustc --version
  '';
}
