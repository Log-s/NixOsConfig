{ self, inputs, ... }: {
  flake.nixosModules.mainHardware = { config, lib, pkgs, modulesPath, ... }: {
    imports = [ (modulesPath + "/installer/scan/not-detected.nix") ];

    boot.loader.systemd-boot.enable = true;
    boot.loader.systemd-boot.configurationLimit = 3; # matches nix-gc in configuration.nix
    boot.loader.efi.canTouchEfiVariables = true;

    # From /etc/nixos/hardware-configuration.nix (nixos-generate-config).
    boot.initrd.availableKernelModules = [ "xhci_pci" "ahci" "usbhid" "usb_storage" "sd_mod" ]; # FIXME
    boot.kernelModules = [ "kvm-intel" ]; # FIXME
    hardware.cpu.intel.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;

    # ── NVIDIA driver ─────────────────────────────────────────────────────
    # Desktop with a single GPU (RTX 2080) and no iGPU, so no PRIME. The
    # nvidia module loads the kernel modules itself and modesetting.enable
    # adds nvidia-drm.modeset=1 — no manual kernelModules/kernelParams.
    services.xserver.videoDrivers = [ "nvidia" ];

    # FIXME: GPU-specific. A laptop with an Intel iGPU + NVIDIA needs
    # hardware.nvidia.prime (offload, intelBusId/nvidiaBusId) — see README.
    hardware.nvidia = {
      modesetting.enable = true;
      open = true;             # open kernel module: NVIDIA's recommendation for Turing and newer
      nvidiaSettings = true;
      package = config.boot.kernelPackages.nvidiaPackages.stable;
    };

    hardware.graphics = {
      enable = true;
      enable32Bit = true;
      # VA-API on NVDEC; LIBVA_DRIVER_NAME=nvidia in configuration.nix selects it.
      extraPackages = [ pkgs.nvidia-vaapi-driver ];
    };

    # ── Filesystems ───────────────────────────────────────────────────────
    fileSystems."/" = {
      device = "/dev/disk/by-uuid/6692818c-bf0e-4ce7-be46-07f40dd31333"; # FIXME
      fsType = "ext4";
    };

    fileSystems."/boot" = {
      device = "/dev/disk/by-uuid/F7F8-52C6"; # FIXME
      fsType = "vfat";
      options = [ "fmask=0077" "dmask=0077" ];
    };

    swapDevices = [ ];

    nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
  };
}
