{ config, pkgs, lib, vars, all-packages, ... }:
{
            # --- NIX SETTINGS ---
            nix.settings.experimental-features = [ "nix-command" "flakes" ];
            # Substituter dari nixConfig flake dijadikan setting sistem agar tidak minta izin tiap rebuild
            nix.settings.substituters = [
              "https://cache.nixos.org"
              "https://nix-community.cachix.org"
            ];
            nix.settings.trusted-public-keys = [
              "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
              "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
            ];
            nixpkgs.config.allowUnfree = true;

            # --- BOOT & KERNEL ---
            boot.loader.systemd-boot.enable = true;
            boot.loader.efi.canTouchEfiVariables = true;
            boot.kernelPackages = pkgs.linuxPackages_latest;
            boot.kernelParams = [ 
              "i915.enable_guc=2"
              "i915.max_vram=4096"
              "i915.enable_fbc=1"
              "i915.enable_psr=1"
              #3.5mm "snd_hda_intel.model=dell-headset-multi"
              "snd_hda_intel.model=headset-mic"
            ];
            boot.initrd.kernelModules = [ "i915" ];
            boot.supportedFilesystems = [ "ntfs" "exfat" ];
            boot.tmp.useTmpfs = true;

            # --- SYSCTL & NETWORK OPTIMIZATION ---
            boot.kernel.sysctl = {
              "kernel.sysrq" = 1;
              # TCP BBR & Buffer Optimization
              "net.core.default_qdisc" = "fq";
              "net.ipv4.tcp_congestion_control" = "bbr";
              "net.core.rmem_max" = 16777216;
              "net.core.wmem_max" = 16777216;
              "net.ipv4.tcp_rmem" = "4096 87380 16777216";
              "net.ipv4.tcp_wmem" = "4096 65536 16777216";
              "net.ipv4.tcp_mtu_probing" = 1;
            };
            

            # --- SYSTEM CORE & SECURITY ---
            networking.hostName = vars.hostname;
            networking.networkmanager.enable = true;
            networking.networkmanager.wifi.backend = "iwd";
            networking.enableIPv6 = false;
            networking.nameservers = [ "1.1.1.1" "1.0.0.1" ];
            services.cloudflare-warp.enable = true;
            
            services.resolved = {
              enable = true;
              settings.Resolve = {
                dnsOverTLS = "true";
                fallbackDns = [ "1.1.1.1#cloudflare-dns.com" ];
              };
            };

            time.timeZone = "Asia/Jakarta";
            security.polkit.enable = true;
            security.rtkit.enable = true; # Wajib untuk Pipewire Realtime
            # PipeWire menggantikan PulseAudio (opsi baru: services.pulseaudio)
            services.pulseaudio.enable = false;
            
            # --- SERVICES & SCHEDULERS ---
            services.dbus.implementation = "broker";
            services.udisks2.enable = true;
            services.gvfs.enable = true;
            services.fstrim.enable = true;
            services.system76-scheduler = {
              enable = true;
              useStockConfig = true;
            };
            systemd.oomd.enable = true;
            system.stateVersion = "26.05";
            programs.dconf.enable = true;
            programs.nix-ld.enable = true;
            programs.appimage.enable = true;
            programs.appimage.binfmt = true;

            # --- BLUETOOTH (TWS) ---
            hardware.bluetooth = {
              enable = true;
              powerOnBoot = true;
              settings.General.Enable = "Source,Sink,Media,Socket";
            };
            services.blueman.enable = true;
            
            virtualisation.docker.enable = true;

            
            systemd.tpm2.enable = false;
            boot.initrd.systemd.tpm2.enable = false;

            # --- HARDWARE & GRAPHICS ---
            hardware.enableAllFirmware = true;
            hardware.graphics = {
              enable = true;
              enable32Bit = true;
              extraPackages = with pkgs; [
                intel-media-driver
                intel-compute-runtime
                vpl-gpu-rt
                intel-vaapi-driver
                libvdpau-va-gl
              ];
            };
                  
            programs.steam = {
	    enable = true;
	      remotePlay.openFirewall = true;
	      dedicatedServer.openFirewall = true;
	    };
            
            environment.systemPackages = all-packages.systemPkgs;
            environment.variables = {
              LIBVA_DRIVER_NAME = "iHD"; # HW Acceleration Intel
              VDPAU_DRIVER = "va_gl";
            };

            environment.shellAliases = {
              nix-switch = "sudo nixos-rebuild switch --flake /home/erel/NixConfig#mainFlake";
              home-switch = "home-manager switch --flake /home/erel/NixConfig#home@niri";
            };

            # --- AUDIO (PIPEWIRE LOW-LATENCY) ---
            services.pipewire = {
              enable = true;
              alsa.enable = true;
              alsa.support32Bit = true;
              pulse.enable = true;
              # JACK: jalankan app dengan `pw-jack` (dari PipeWire), bukan jack.enable

              # Stabilitas & Low Latency
              extraConfig.pipewire."92-low-latency" = {
                "context.properties" = {
                  "default.clock.rate" = 48000;
                  "default.clock.quantum" = 1024;
                  "default.clock.min-quantum" = 512;
                  "default.clock.max-quantum" = 2048;
                };
              };

              # Matikan auto-suspend agar tidak ada jeda audio (pop noise)
              wireplumber.extraConfig."10-disable-suspension" = {
                "monitor.alsa.rules" = [
                  {
                    matches = [ { "node.name" = "~alsa_output.*"; } ];
                    actions = {
                      update-props = {
                        "session.suspend-on-idle" = false;
                      };
                    };
                  }
                ];
              };
            };

            # --- FONT & DESKTOP ---
            fonts.packages = with pkgs; [
              nerd-fonts.monaspace
              #nerd-fonts.jetbrains-mono
              noto-fonts
              noto-fonts-cjk-sans
              noto-fonts-color-emoji
              twemoji-color-font
            ];

            fonts.fontconfig = {
              enable = true;
              antialias = true;
              hinting = {
                enable = true;
                autohint = false; # Biarkan instruksi asli Monaspace yang bekerja
                style = "slight"; # Paling netral, menjaga bentuk kurva Neon tetap bulat
                };
                subpixel = {
                rgba = "rgb";
                lcdfilter = "default";
              };
              # Memastikan Monaspace Neon dikenali sebagai urutan pertama monospace
              defaultFonts.monospace = [ "Monaspace Neon" "Monaspace Neon Var" ];
            };
            
            xdg.portal = {
              enable = true;
              extraPortals = [ pkgs.xdg-desktop-portal-gnome pkgs.xdg-desktop-portal-gtk ];
              config.common.default = "gnome";
            };

            programs.niri.enable = true;

            # --- USERS ---
            users.users.${vars.user} = {
              isNormalUser = true;
              extraGroups = [ "input" "uinput" "wheel" "networkmanager" "video" "render" "docker" ];
            };
          }
