{ self, inputs, ... }: {

  flake.nixosModules.mainConfiguration = { pkgs, lib, config, ... }: {
    imports = [
      self.nixosModules.mainHardware
      self.nixosModules.niri
      self.nixosModules.packages
      self.nixosModules.claude
      self.nixosModules.shell
      self.nixosModules.libvirt
      self.nixosModules.hosts
      self.nixosModules.tailscale
    ];

    system.stateVersion = "25.11";

    nix.settings = {
      experimental-features = [ "nix-command" "flakes" ];
      # Noctalia pre-built binaries (avoids local compilation of Quickshell)
      extra-substituters      = [ "https://noctalia.cachix.org" ];
      extra-trusted-public-keys = [
        "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
      ];
      # Hard-link identical files in the store as they are added.
      auto-optimise-store = true;
    };

    # ── Garbage collection: keep the last 3 system generations ────────────
    # nix.gc can only prune generations by age (--delete-older-than), so the
    # count-based pruning runs as a pre-step: `+3` keeps the 3 most recent
    # generations (current included) plus any newer than the current one.
    # The GC itself then only removes store paths nothing references anymore.
    # home-manager runs as a NixOS module (no separate user profile), so its
    # generations live and die with the system ones.
    # boot.loader.grub.configurationLimit (hardware.nix) matches, so every boot
    # menu entry is a generation that still exists.
    nix.gc = {
      automatic  = true;
      dates      = "weekly";
      persistent = true; # catch up on the next boot if the machine was off
    };
    systemd.services.nix-gc.preStart = ''
      ${config.nix.package}/bin/nix-env --profile /nix/var/nix/profiles/system \
        --delete-generations +3
    '';

    time.timeZone = "Europe/Paris";

    i18n.defaultLocale = "en_GB.UTF-8";
    i18n.extraLocaleSettings = {
      LC_ADDRESS        = "fr_FR.UTF-8";
      LC_IDENTIFICATION = "fr_FR.UTF-8";
      LC_MEASUREMENT    = "fr_FR.UTF-8";
      LC_MONETARY       = "fr_FR.UTF-8";
      LC_NAME           = "fr_FR.UTF-8";
      LC_NUMERIC        = "fr_FR.UTF-8";
      LC_PAPER          = "fr_FR.UTF-8";
      LC_TELEPHONE      = "fr_FR.UTF-8";
      LC_TIME           = "fr_FR.UTF-8";
    };

    console.keyMap = "fr";
    services.xserver.xkb = {
      layout  = "fr";
      variant = "azerty";
    };

    users.users.log_s = {
      isNormalUser = true;
      extraGroups  = [ "wheel" "docker" "video" "networkmanager" "wireshark" "libvirtd" ];
    };

    security.sudo.wheelNeedsPassword = true;

    services.greetd = {
      enable = true;
      settings.default_session = {
        command = "${pkgs.tuigreet}/bin/tuigreet --cmd niri-session";
        user    = "greeter";
      };
    };

    services.openssh = {
      enable = true;
      settings = {
        PasswordAuthentication = true;
        PermitRootLogin        = "no";
      };
    };

    # Disabled to allow inbound reverse-shell callbacks on arbitrary ports.
    networking.firewall.enable = false;

    # ── Noctalia requirements ─────────────────────────────────────────────
    networking.networkmanager.enable   = true;
    hardware.bluetooth.enable          = true;
    hardware.bluetooth.powerOnBoot     = true;
    services.blueman.enable            = true;
    services.power-profiles-daemon.enable = true;

    # dconf is needed for GTK/GSettings sync (noctalia syncGsettings)
    programs.dconf.enable = true;

    # enable nix-ld to run non nixos binaries
    programs.nix-ld.enable = true;
    programs.wireshark = {
      enable  = true;
      package = pkgs.wireshark; # default is wireshark-cli (no GUI)
    };

    # Calendar widget in noctalia control center
    services.gnome.evolution-data-server.enable = true;

    # ── NVIDIA + Wayland ──────────────────────────────────────────────────
    # Qt theming (qt6ct) is set up by home-manager in home/log_s/gtk.nix.
    # The NVIDIA GPU is the only GPU, so point GBM/GLX/VA-API at its stack.
    environment.sessionVariables = {
      GBM_BACKEND          = "nvidia-drm";
      __GLX_VENDOR_LIBRARY_NAME = "nvidia";
      LIBVA_DRIVER_NAME    = "nvidia";
      NVD_BACKEND          = "direct"; # nvdec VA-API backend
    };

    # ── Podman container registries ───────────────────────────────────────
    # The old `registries.search` option mapped to the V1 registries.conf
    # format that Podman 6 dropped; use the V2 settings attrset instead.
    virtualisation.containers.registries.settings.unqualified-search-registries = [ "docker.io" ];

    # ── Font defaults ─────────────────────────────────────────────────────
    fonts.fontconfig.defaultFonts = {
      monospace = [ "JetBrainsMono Nerd Font Mono" "monospace" ];
    };
  };

}
