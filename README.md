# NixOS Config

Personal NixOS flake configuration. Niri window manager, Noctalia shell, home-manager for dotfiles.

## Applying to an existing NixOS install (graphical installer)

If you installed NixOS via the graphical installer rather than directly from the flake, use this
workflow after the first boot.

### 1. Clone the repo

No SSH key exists on a fresh install, so clone over HTTPS. `pciutils` provides `lspci`, needed in
step 3.

```bash
nix-shell -p git pciutils
git clone https://github.com/Log-s/NixOsConfig.git ~/NixOsConfig
```

Once the config is applied and an SSH key is set up (see `home/log_s/ssh.nix`), switch the remote
back to SSH if you want to push:

```bash
git -C ~/NixOsConfig remote set-url origin git@github.com:Log-s/NixOsConfig.git
```

### 2. Update hardware.nix for this machine

The graphical installer generated a hardware config for your machine at `/etc/nixos/`. Use it to
update `hardware.nix` in the repo. Every machine-specific line is marked `# FIXME`:

```bash
cat /etc/nixos/hardware-configuration.nix
grep -n FIXME ~/NixOsConfig/modules/hosts/main/hardware.nix
```

Copy over the filesystem UUIDs (`/` and `/boot`), `boot.initrd.availableKernelModules` and
`boot.kernelModules`. Also check that the bootloader settings match your partition layout.

### 3. Check the GPU setup

```bash
lspci -D | grep -Ei 'vga|3d|display'
```

The config targets a single NVIDIA GPU. If that's all `lspci` lists, nothing to do. If it also
lists an Intel iGPU (a laptop), add PRIME offload to `hardware.nix` with both bus IDs:

```bash
lspci -D | grep -Ei 'vga|3d|display'
# 0000:00:02.0 VGA compatible controller: Intel Corporation ...
# 0000:01:00.0 3D controller: NVIDIA Corporation ...
```

`lspci` prints `domain:bus:device.function` in **hexadecimal**; NixOS expects
`PCI:bus:device:function` in **decimal**. Drop the domain, replace the `.` with `:`, and convert
each field from hex (e.g. `0000:00:02.0` → `PCI:0:2:0`, `0000:01:00.0` → `PCI:1:0:0`,
`0000:0a:00.0` → `PCI:10:0:0`). Set them in `modules/hosts/main/hardware.nix`:

```nix
hardware.nvidia.prime = {
  offload = { enable = true; enableOffloadCmd = true; }; # adds `nvidia-offload`
  intelBusId  = "PCI:0:2:0";
  nvidiaBusId = "PCI:1:0:0";
};
```

On such a laptop, also drop `GBM_BACKEND` / `__GLX_VENDOR_LIBRARY_NAME` from
`configuration.nix`: they force every app onto the NVIDIA GPU, which defeats offload.

### 4. Switch to the flake config

```bash
cd ~/NixOsConfig
sudo nixos-rebuild switch --flake .#main
```

Nix will build the full system from the flake and activate it. Home-manager runs as part of the
same build and deploys all dotfiles. Log out and back in (or reboot) to pick up the new shell,
niri session, and noctalia.

### 5. Post-install steps (manual, one-time)

These cannot be automated via Nix:
- If apps are not themed after the first login, switch the color scheme once in Noctalia to force
  every template to render.
- Monitors: arrange them in `nwg-displays` and click Apply. The layout is saved to
  `~/.config/niri/monitor.kdl`, outside git, which niri includes and reloads automatically.
- Vesktop: log in. The Noctalia theme is already enabled by home-manager.
- Firefox → pywalfox extension → "Fetch Pywal colors"
- Obsidian: launch, open `~/.obsidian/Vaults` as vault, configure plugins manually
- Caido MCP server: with Caido running, `caido-mcp-server login` (browser OAuth; re-run when the
  token expires)

## Day-to-day commands

```bash
# Rebuild and switch (run from ~/NixOsConfig on the target machine)
sudo nixos-rebuild switch --flake .#main

# Build without switching (check for errors)
sudo nixos-rebuild build --flake .#main

# Show full error trace
sudo nixos-rebuild switch --flake .#main --show-trace

# Update all flake inputs
nix flake update

# Generations: a weekly nix-gc timer keeps the last 3 and collects the rest
# (configuration.nix); the boot menu is capped at 3 entries to match.
nixos-rebuild list-generations # list
sudo systemctl start nix-gc # run the cleanup now
sudo nix-collect-garbage -d # remove ALL old generations (no rollback left)
sudo nixos-rebuild switch --flake .#main # refresh boot menu entries
```

## Project structure

```
.
├── flake.nix                          # Entry point — inputs and flake-parts wiring
├── assets/
│   └── wallpapers/                    # Wallpaper images deployed to ~/Pictures/Wallpapers via home.file
├── modules/                           # Auto-loaded by import-tree as flake-parts modules
│   ├── parts.nix                      # Supported systems (x86_64-linux, aarch64-linux, …)
│   ├── features/
│   │   ├── niri.nix                   # Niri WM: wrapped build, keybinds, ~/.config/niri/config.kdl link
│   │   ├── noctalia.nix               # Exposes packages.myNoctalia from the official flake
│   │   ├── packages.nix               # System packages, Java, Docker/Podman, fonts, XDG portal
│   │   ├── claude.nix                 # Claude Code: system-wide rtk hook (/etc/claude-code/managed-settings.json)
│   │   ├── shell.nix                  # System-level zsh (registers it in /etc/shells)
│   │   ├── libvirt.nix                # KVM/QEMU: libvirtd, virt-manager, nat-net + host-only networks
│   │   ├── hosts.nix                  # Extra /etc/hosts aliases
│   │   └── noctalia/
│   │       └── config.toml            # Noctalia v5 settings (bar, theme, wallpaper, templates, …)
│   └── hosts/
│       └── main/
│           ├── default.nix            # Builds nixosConfigurations.main, wires home-manager
│           ├── configuration.nix      # Main NixOS config: locale, users, services, imports
│           └── hardware.nix           # Machine-specific hardware (FIXME markers: update per install)
└── home/
    └── log_s/                         # Home-manager config for user log_s
        ├── default.nix                # Entry point — imports all home modules below
        ├── shell.nix                  # Zsh user config: oh-my-zsh, aliases, fzf integration
        ├── alacritty.nix              # Alacritty: font only (colors from noctalia template)
        ├── tmux.nix                   # Tmux: vi mode, Ctrl+S prefix, wl-clipboard integration
        ├── noctalia.nix               # Noctalia home-manager module + systemd user service
        ├── gtk.nix                    # GTK/Qt theming: adw-gtk3-dark, Adwaita icons, qt6ct → noctalia palette
        ├── spicetify.nix              # Spotify theming via spicetify-nix (Comfy/catppuccin-mocha)
        ├── firefox.nix                # Firefox: profile, settings, NUR extensions, pywalfox
        ├── vscodium.nix               # VSCodium: Catppuccin theme, ms-python, SARIF viewer, copy-with-line-numbers
        ├── helix.nix                  # Helix: noctalia_dracula custom theme (Dracula palette)
        ├── git.nix                    # Git: user identity, defaultBranch=main, pull.rebase
        ├── vesktop.nix                # Enables the noctalia Vesktop theme (jq merge into settings.json)
        ├── ssh.nix                    # SSH: GitHub match-block (git@github.com → id_ed25519)
        ├── tools.nix                  # Git-clones pentesting tools + pipx installs into ~/Tools/
        ├── claude.nix                 # Claude Code: generates ~/.claude/RTK.md via `rtk init --no-patch`
        └── xdg.nix                    # XDG user dirs, home cleanup
```

## Architecture

### Module loading

`flake.nix` delegates everything to `flake-parts` and uses `import-tree` to auto-load **every
`.nix` file under `modules/`** as a flake-parts module. Adding a file to `modules/` is enough for
it to be picked up — there is no manual imports list in `flake.nix`.

Each file in `modules/` must be a valid flake-parts module (top-level function receiving
`{ self, inputs, ... }`). They expose outputs via `flake.nixosModules.*`,
`flake.nixosConfigurations.*`, or `perSystem`.

### Two-layer structure

`modules/` contains system-level NixOS config. `home/` contains user-level dotfiles managed by
home-manager. They are kept separate because import-tree would try to load home-manager modules as
flake-parts modules (and fail). The home config is wired in explicitly from
`modules/hosts/main/default.nix`.

### How a feature gets activated

1. A feature file (e.g. `modules/features/packages.nix`) defines
   `flake.nixosModules.packages = { pkgs, ... }: { ... }`.
2. `modules/hosts/main/configuration.nix` lists it in `imports = [ self.nixosModules.packages … ]`.
3. `modules/hosts/main/default.nix` builds the final `nixosSystem` and wires in home-manager.

### Niri + Noctalia (wrapper-modules pattern)

Niri is built via `inputs.wrapper-modules.wrappers.niri.wrap` in `modules/features/niri.nix`,
producing `packages.myNiri`. Settings are expressed as a Nix attrset — wrapper-modules converts
them to KDL at build time.

Noctalia is exposed as `packages.myNoctalia` from `inputs.noctalia.packages.*`. niri's keybinds
call it by store path; the shell itself runs as a systemd user service
(`programs.noctalia.systemd.enable`) tied to niri's `graphical-session.target`.

niri reads the store config directly (the wrapper sets `NIRI_CONFIG`). That config ends with
`include optional=true` lines for two runtime-generated files in `~/.config/niri/`:
`noctalia.kdl` (border/focus-ring colors from noctalia's niri template) and `monitor.kdl` (output
layout from nwg-displays). home-manager also installs a copy of the generated config at
`~/.config/niri/config.kdl`, where both tools look for their include line and noctalia's
keybind-cheatsheet plugin (`Mod+Shift+,`) reads the binds. The copy has wrapper-modules'
quoting stripped from node names and property keys, which that parser requires, and is
re-validated with `niri validate` at build time. Each bind sets `hotkey-overlay-title`, which
provides its description both there and in niri's own hotkey overlay.

Noctalia is driven from niri keybinds through its CLI: `noctalia msg <command>` (v5) — for example
`msg panel-toggle launcher`, `msg settings-toggle`, `msg window-switcher`, `msg lock`.

### Noctalia theming

Noctalia centrally themes most apps via its template system. Active templates are listed in
`modules/features/noctalia/config.toml` under `[theme.templates]`: `builtin_ids` for templates
shipped with noctalia, `community_ids` for ones fetched from the community catalog and cached in
`~/.local/state/noctalia/community-templates`. Run `noctalia theme --list-templates` to see both
catalogs.

The palette itself comes from the wallpaper (`[theme] source = "wallpaper"`, `mode = "dark"`), so
changing the wallpaper re-renders every active template. Apps that follow automatically:

- **Alacritty** — writes `~/.config/alacritty/themes/noctalia.toml`
- **GTK 3 / GTK 4** — adw-gtk3-dark theme + the gtk3/gtk4 templates
- **Qt / btop / niri** — built-in templates (qt6ct is pre-pointed at the generated palette; niri
  picks up `noctalia.kdl` through an include)
- **Helix** — built-in template writes `~/.config/helix/themes/noctalia.toml` (`programs.helix`
  selects it by name)
- **Vesktop** — the `discord` community template writes `~/.config/vesktop/themes/noctalia.theme.css`
  (enable it once in Vesktop's Themes pane)
- **Obsidian** — the `obsidian` community template writes a `noctalia` CSS snippet into each vault
- **Firefox** — the `pywalfox` community template writes `~/.cache/wal/colors.json` and runs
  `pywalfox update`

Not wallpaper-driven:

- **Spotify** — spicetify-nix bakes `colors.css` into the read-only store at build time, so the
  `spicetify` community template's output in `~/.config/spicetify/` is never read. Change
  `colorScheme` in `home/log_s/spicetify.nix` and rebuild instead.
- **VSCodium** — themed by extension (Catppuccin)


### Flake inputs

| Input | Purpose |
|-------|---------|
| `nixpkgs` | Main package set (nixos-unstable) |
| `flake-parts` | Flake output organization |
| `import-tree` | Auto-loads all `.nix` files under `modules/` |
| `wrapper-modules` | Builds niri with settings baked in at compile time |
| `home-manager` | User-level dotfile management |
| `noctalia` | Official noctalia v5 shell flake (binary cache: noctalia.cachix.org; nixpkgs deliberately not followed so cache hits are preserved) |
| `spicetify-nix` | Spotify theming (patches Spotify at build time) |
| `nur` | Nix User Repository — used for Firefox extensions (rycee's firefox-addons) |
| `nix-vscode-extensions` | Full Open VSX + VS Code Marketplace mirror for VSCode extensions |
