{ pkgs, lib, ... }:

{
  imports = [ ./env-switch.nix ];
  # --- DARK MODE ENVIRONMENT & VARIABLES (Optimasi Wayland) ---
  home.sessionVariables = {
    NIXOS_OZONE_WL = "1";
    MOZ_ENABLE_WAYLAND = "1";
    SDL_VIDEODRIVER = "wayland";
    QT_QPA_PLATFORM = "wayland;xcb";
    XDG_CURRENT_DESKTOP = "niri";
    XDG_SESSION_DESKTOP = "niri";
    XDG_SESSION_TYPE = "wayland";
    LIBGL_ALWAYS_SOFTWARE = "0";
    _JAVA_AWT_WM_NONREPARENTING = "1";
    # Interpreter v40 sangat direkomendasikan untuk font modern seperti Monaspace
    FREETYPE_PROPERTIES = "truetype:interpreter-version=40";
    # Memaksa QT dan GTK menggunakan mode gelap
    QT_QPA_PLATFORMTHEME = lib.mkForce "gnome";
    QT_STYLE_OVERRIDE = "adwaita-dark";
    ADW_DISABLE_PORTAL = "0"; # Mengikuti portal dark mode
    GTK_THEME = "Adwaita:dark"; # Hard-set dark theme untuk performa
    # Memaksa hardware memakai mode performa pada rendering Wayland
    INTEL_DEBUG = "nocsum";
  };

  # --- GTK CONFIG (Performa Tinggi) ---
  gtk = {
    enable = true;
    theme = {
      name = "Adwaita-dark";
      package = pkgs.gnome-themes-extra;
    };
    iconTheme = {
      name = "Adwaita";
      package = pkgs.adwaita-icon-theme;
    };
    gtk3.extraConfig = {
      gtk-application-prefer-dark-theme = 1;
    };
    gtk4.extraConfig = {
      gtk-application-prefer-dark-theme = 1;
    };
  };

  # --- QT CONFIG ---
  qt = {
    enable = true;
    platformTheme.name = "adwaita";
    style.name = "adwaita-dark";
  };

  # --- DCONF / GSETTINGS (Sangat Efisien) ---
  dconf.settings = {
    "org/gnome/desktop/interface" = {
      color-scheme = "prefer-dark"; # Standar baru Wayland/GNOME
      gtk-theme = "Adwaita-dark";
    };
  };
              
  # --- GIT CONFIG ---
  programs.git = {
    enable = true;
    settings = {
      user.name = "Erel Starluson";
      user.email = "erelstarluson@gmail.com";
      core.editor = "codium --wait";
      diff.tool = "default-difftool";
      "difftool \"default-difftool\"" = {
        cmd = "codium --wait --diff \$LOCAL \$REMOTE";
      };
    };
  };

  # --- TERMINAL (KITTY) ---
  programs.kitty = {
    enable = true;
    font = {
      name = "Monaspace Neon";
      size = 12.0;
    };
    settings = {
      # --- OPTIMASI VISUAL ---
    # Mengaktifkan ligatur (simbol seperti -> => != menjadi satu simbol cantik)
    disable_ligatures = "never";

    # --- MONASPACE SPECIAL: TEXTURE HEALING ---
    # Fitur unik Monaspace agar spasi karakter lebih proporsional
    font_features = "MonaspaceNeon-Regular +calt +liga +dlig";

    # --- PENGATURAN KETEBALAN (Optional) ---
    # Jika font terasa terlalu tipis atau tebal pada Skylake Anda
    bold_font        = "auto";
    italic_font      = "auto";
    bold_italic_font = "auto";

      window_padding_width = 25;
      confirm_os_window_close = 0;
      enable_audio_bell = "no";
      cursor_shape = "beam";
      cursor_blink = "on";
      cursor_trail = 1;
      tab_bar_edge = "bottom";
      tab_bar_style = "powerline";
      tab_powerline_style = "slanted";
      tab_title_template = "{title}{' :{}:'.format(num_windows) if num_windows > 1 else ''}";
      scrollback_lines = 10000;
      shell_integration = "no-rc";
      shell = "${pkgs.bashInteractive}/bin/bash";
    };
    keybindings = {
      "ctrl+shift+c" = "copy_to_clipboard";
      "ctrl+shift+v" = "paste_from_clipboard";
    };
  };

  # --- LAUNCHER (FUZZEL) ---
  programs.fuzzel = {
    enable = true;
    settings = {
      main = {
        terminal = "kitty";
        layer = "overlay"; 
        prompt = "'❯ '";
        icons-enabled = "yes";
      };
      colors = {
        background = "000000ff";
        text = "ffffffff";
        prompt = "586e75ff";
        placeholder = "93a1a1ff";
        input = "ffffffff";
        match = "cb4b16ff";
        selection = "333333ff";
        selection-text = "ffffffff";
        selection-match = "cb4b16ff";
        border = "555555ff";
      };
    };
  };

  # --- STATUS BAR (WAYBAR) ---
  programs.waybar = {
    enable = true;
    package = pkgs.waybar;
    settings = {
      mainBar = {
        layer = "top";
        position = "top";
        height = 30;
        spacing = 4;
        modules-left = [ "wlr/workspaces" "custom/sep" "wlr/taskbar" "custom/sep" ];
        modules-right = [ "custom/sep" "network" "custom/sep" "memory" "custom/sep" "clock" "custom/sep" ];

        "wlr/workspaces" = {
          disable-scroll = true;
          all-outputs = true;
          format = "{name}";
        };
        "wlr/taskbar" = {
          format = "{icon}";
          max-length = 10;
          on-click = "activate";
          icon-size = 16;
        };
        "clock" = { format-alt = "{:%Y-%m-%d}"; };
        "cpu" = { format = "CPU: {usage}%"; tooltip = false; };
        "memory" = { format = "Mem: {used}GiB"; };
        "disk" = { interval = 60; path = "/"; format = "Disk: {free}"; };
        "network" = {
          format = "Online";
          format-disconnected = "Disconnected ⚠";
        };
        "custom/sep" = { format = "|"; interval = "once"; };
      };
    };
    style = ''
      @define-color bg    #1a1b26; 
      @define-color fg    #a9b1d6; 
      @define-color blk   #32344a; 
      @define-color red   #f7768e; 
      @define-color grn   #9ece6a; 
      @define-color ylw   #e0af68; 
      @define-color blu   #7aa2f7; 
      @define-color mag   #ad8ee6; 
      @define-color cyn   #0db9d7; 
      @define-color brblk #444b6a; 
      @define-color white #ffffff; 

      * {
          font-family: "Monaspace Neon","JetBrainsMono Nerd Font", monospace;
          font-size: 16px;
          font-weight: bold;
          border: none;
          border-radius: 0;
      }

      window#waybar {
          background-color: @bg;
          color: @fg;
      }

      #workspaces button {
          padding: 0 6px;
          color: @cyn;
          background: transparent;
          border-bottom: 3px solid @bg;
      }
      
      #workspaces button.focused,
      #workspaces button.active {
          color: @white;
          border-bottom: 3px solid @mag;
      }

      #workspaces button.urgent {
          background-color: @red;
          color: @white;
      }

      #clock, #custom-sep, #cpu, #memory, #disk, #network {
          padding: 0 8px;
          color: @white;
      }

      #custom-sep { color: @brblk; }
      #clock { color: @cyn; border-bottom: 4px solid @cyn; }
      #disk { color: @ylw; border-bottom: 4px solid @ylw; }
      #memory { color: @mag; border-bottom: 4px solid @mag; }
      #cpu { color: @grn; border-bottom: 4px solid @grn; }
      #network { color: @blu; border-bottom: 4px solid @blu; }
    '';
  };

  # --- MULTIMEDIA (MPV) ---
  programs.mpv = {
    enable = true;
    scripts = with pkgs.mpvScripts; [ mpris thumbfast ];
    config = {
      ytdl-format = "bestvideo[vcodec^=avc1]+bestaudio/best";
      hwdec = "auto-safe";
      vo = "gpu-next";
      profile = "gpu-hq";
      gpu-context = "wayland";
      hwdec-codecs = "h264,vc1,wmv3,hevc,vp8,vp9,av1";
      vd-lavc-dr = "yes";
    };
  };

  # --- RECORDING (OBS STUDIO) ---
  programs.obs-studio = {
    enable = true;
    plugins = with pkgs.obs-studio-plugins; [
      obs-vaapi
      obs-pipewire-audio-capture
      obs-vkcapture
    ];
  };

  # ==========================================
  # --- NIRI CONFIGURATION (KDL) ---
  # ==========================================
  xdg.configFile."niri/config.kdl" = {
    force = true;
    text = ''
    prefer-no-csd

    hotkey-overlay {
        skip-at-startup
    }

    input {
        keyboard {
            xkb {
                // Tambahkan layout di sini jika perlu
            }
        }

        touchpad {
            tap
            // natural-scroll
        }
        touch {
        // Jika kursor tidak muncul saat menyentuh layar HP,
        // coba paksa pemetaan ke output utama
        //map-to-output "eDP-1" 
    	}
    }

    output "eDP-1" {
        //mode "2560x1440@60"
        mode "1920x1080@60"
        //scale 1.5
        transform "normal"
        position x=1280 y=0
    }

    layout {
        gaps 16
        center-focused-column "never"

        preset-column-widths {
            proportion 0.33333
            proportion 0.5
            proportion 0.66667
        }

        default-column-width { proportion 0.5; }

        focus-ring {
            width 4
            active-color "#7fc8ff"
            inactive-color "#505050"
        }

        border { off; }

        shadow {
            softness 30
            spread 5
            offset x=0 y=5
            color "#0007"
        }
    }

    // --- Autostart ---
    spawn-sh-at-startup "qs -c ~/.config/quickshell/noctalia-shell"
    spawn-at-startup "waybar"
    // Optimasi: Membunuh instance swaybg lama sebelum menjalankan yang baru
    spawn-sh-at-startup "pkill swaybg || true; swaybg -i ~/NixConfig/images/1349198.png"

    screenshot-path "~/Pictures/Screenshots/Screenshot from %Y-%m-%d %H-%M-%S.png"

    // --- Window Rules ---
    window-rule {
        match app-id=r"\.exe$"
        open-fullscreen true
    }
    window-rule {
        match app-id=r#"^org\.wezfurlong\.wezterm$"#
        default-column-width {}
    }
    window-rule {
        match app-id=r#"firefox$"# title="^Picture-in-Picture$"
        open-floating true
    }
    window-rule {
        match app-id="firefox"
        match app-id="steam_proton"
        match app-id="librewolf"
        open-maximized true
    }
    window-rule {
        match is-floating=true
        open-floating true
    }

    // --- Shortcut Keyboard (Binds) ---
    binds {
        Mod+Shift+Slash { show-hotkey-overlay; }
        Mod+Return { spawn "kitty"; }
        Mod+Space { spawn "~/.local/bin/fuzzel"; }
        Mod+Shift+L { spawn "${pkgs.swaylock-effects}/bin/swaylock" "-f" "--screenshots" "--clock" "--timestr" "%H:%M" "--datestr" "%A, %d %B" "--indicator" "--effect-blur" "7x5"; }
        //{ spawn-sh "swaylock -f --screenshots --clock --indicator --effect-blur 7x5"; }
        Mod+O { toggle-overview; }
        Mod+Q { close-window; }
        Mod+Shift+R { spawn "niri" "msg" "action" "reload-config"; }
        Mod+Shift+E { quit; }
        Ctrl+Alt+Delete { quit; }
        Mod+Shift+P { power-off-monitors; }
        Mod+Escape allow-inhibiting=false { toggle-keyboard-shortcuts-inhibit; }

        XF86AudioRaiseVolume allow-when-locked=true { spawn "wpctl" "set-volume" "@DEFAULT_AUDIO_SINK@" "0.1+"; }
        XF86AudioLowerVolume allow-when-locked=true { spawn "wpctl" "set-volume" "@DEFAULT_AUDIO_SINK@" "0.1-"; }
        XF86AudioMute        allow-when-locked=true { spawn "wpctl" "set-mute" "@DEFAULT_AUDIO_SINK@" "toggle"; }
        XF86AudioMicMute     allow-when-locked=true { spawn "wpctl" "set-mute" "@DEFAULT_AUDIO_SOURCE@" "toggle"; }
        XF86MonBrightnessUp   allow-when-locked=true { spawn "brightnessctl" "set" "+2%"; }
        XF86MonBrightnessDown allow-when-locked=true { spawn "brightnessctl" "set" "2%-"; }

        XF86AudioPlay  { spawn "playerctl" "play-pause"; }
        XF86AudioNext  { spawn "playerctl" "next"; }
        XF86AudioPrev  { spawn "playerctl" "previous"; }

        Mod+Left  { focus-column-left; }
        Mod+Down  { focus-window-down; }
        Mod+Up    { focus-window-up; }
        Mod+Right { focus-column-right; }
        Mod+H     { focus-column-left; }
        Mod+J     { focus-window-down; }
        Mod+K     { focus-window-up; }
        Mod+L     { focus-column-right; }
        
        Mod+Alt+Left  { focus-monitor-left; }
        Mod+Alt+Right { focus-monitor-right; }
        Mod+Alt+H     { focus-monitor-left; }
        Mod+Alt+L     { focus-monitor-right; }

        Mod+Ctrl+Left  { move-column-left; }
        Mod+Ctrl+Down  { move-window-down; }
        Mod+Ctrl+Up    { move-window-up; }
        Mod+Ctrl+Right { move-column-right; }
        Mod+Ctrl+H     { move-column-left; }
        Mod+Ctrl+J     { move-window-down; }
        Mod+Ctrl+K     { move-window-up; }
        Mod+Ctrl+L     { move-column-right; }

        Mod+Page_Down { focus-workspace-down; }
        Mod+Page_Up   { focus-workspace-up; }
        Mod+U         { focus-workspace-down; }
        Mod+I         { focus-workspace-up; }
        Mod+Ctrl+U    { move-column-to-workspace-down; }
        Mod+Ctrl+I    { move-column-to-workspace-up; }

        Mod+1 { focus-workspace 1; }
        Mod+2 { focus-workspace 2; }
        Mod+3 { focus-workspace 3; }
        Mod+4 { focus-workspace 4; }
        Mod+5 { focus-workspace 5; }
        Mod+6 { focus-workspace 6; }
        Mod+7 { focus-workspace 7; }
        Mod+8 { focus-workspace 8; }
        Mod+9 { focus-workspace 9; }
        Mod+Shift+1 { move-column-to-workspace 1; }
        Mod+Shift+2 { move-column-to-workspace 2; }
        Mod+Shift+3 { move-column-to-workspace 3; }
        Mod+Shift+4 { move-column-to-workspace 4; }
        Mod+Shift+5 { move-column-to-workspace 5; }
        Mod+Shift+6 { move-column-to-workspace 6; }
        Mod+Shift+7 { move-column-to-workspace 7; }
        Mod+Shift+8 { move-column-to-workspace 8; }
        Mod+Shift+9 { move-column-to-workspace 9; }

        Mod+BracketLeft  { consume-or-expel-window-left; }
        Mod+BracketRight { consume-or-expel-window-right; }
        Mod+Comma        { consume-window-into-column; }
        Mod+Period       { expel-window-from-column; }
        Mod+R            { switch-preset-column-width; }
        Mod+F            { maximize-column; }
        Mod+Shift+F      { fullscreen-window; }
        Mod+C            { center-column; }
        Mod+Minus        { set-column-width "-10%"; }
        Mod+Equal        { set-column-width "+10%"; }
        Mod+V            { toggle-window-floating; }
        Mod+W            { toggle-column-tabbed-display; }

        Print      { screenshot; }
        Ctrl+Print { screenshot-screen; }
        Alt+Print  { screenshot-window; }
    }
    '';
  };

  services.swayidle = {
    enable = true;
    systemdTargets = ["graphical-session.target"]; 
    
    events =
      { 
       "before-sleep" = "sh -c '${pkgs.swaylock-effects}/bin/swaylock -f --screenshots --clock --timestr \"%%H:%%M\" --indicator --effect-blur 7x5'";  
        "lock" = "sh -c '${pkgs.swaylock-effects}/bin/swaylock -f --screenshots --clock --timestr \"%%H:%%M\" --indicator --effect-blur 7x5'"; 
      };

    timeouts = [
      {
        timeout = 300;
        command = "sh -c '${pkgs.swaylock-effects}/bin/swaylock -f --screenshots --clock --timestr \"%%H:%%M\" --indicator --effect-blur 7x5'";
      }
      {
        timeout = 1800;
        command = "systemctl suspend";
      }
    ];
  };

  # --- PLACEHOLDER ---
  xdg.configFile."swaybg/config".text = "";

  # --- SHELL & AUTOSTART ---
  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
    enableBashIntegration = true;
  };

  programs.bash = {
    enable = true;
    enableCompletion = false;
    shellAliases = {
    # Trik agar sudo bisa menjalankan alias
    sudo = "sudo "; 
    
    # Alias ncgd untuk pembersihan dan rebuild
    ncgd = "sudo nix-collect-garbage --delete-old && sudo nixos-rebuild switch --flake ~/NixConfig#mainFlake";
    reb = "sudo nixos-rebuild switch --flake ~/NixConfig#mainFlake";
    home-switch = "home-manager switch --flake ~/NixConfig#home@niri";
  };
    initExtra = lib.mkMerge [
      (lib.mkOrder 100 ''
        if [[ $- == *i* ]] && [[ -n "''${BASH_VERSION:-}" ]] && [[ "''${0##*/}" != sh ]]; then
          shopt -u posix 2>/dev/null || true
          if shopt -s progcomp 2>/dev/null; then
            if [[ ! -v BASH_COMPLETION_VERSINFO ]] && [[ -r "${pkgs.bash-completion}/etc/profile.d/bash_completion.sh" ]]; then
              . "${pkgs.bash-completion}/etc/profile.d/bash_completion.sh"
            fi
          fi
        fi
      '')
      (lib.mkOrder 900 ''
        # uv global tools (graphify, dll)
        export PATH="$HOME/.local/bin:$PATH"

        # Auto-start Niri di TTY1
        if [[ -z "$DISPLAY" && "$(tty)" = "/dev/tty1" && -z "$NIRI_LOADED" ]]; then
          export NIRI_LOADED=1
          exec niri-session
        fi
      '')
    ];
  };
}
