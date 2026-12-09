{ self, pkgs, ... }: {
  programs.noctalia = {
    enable = true;
    # Same package the niri binds call, so there is one noctalia in the closure.
    package = self.packages.${pkgs.stdenv.hostPlatform.system}.myNoctalia;

    # Started by a systemd user service bound to graphical-session.target
    # (which niri-session brings up) instead of niri's spawn-at-startup:
    # restarted on crash, and on every switch that changes config.toml.
    systemd.enable = true;

    # v5 is configured with a single TOML file (v4's settings.json + plugins.json
    # are gone). Passing the path directly keeps the comments in that file; the
    # module still runs `noctalia config validate` on it at build time.
    settings = ../../modules/features/noctalia/config.toml;
  };

  # Deploy wallpaper into the directory noctalia watches.
  # home.file creates a read-only symlink from the nix store, which is fine
  # for display purposes. Adding images here is the only way to add wallpapers
  # declaratively; noctalia picks from the directory at random (only one image
  # means it always uses this one).
  home.file."Pictures/Wallpapers/rafale.png".source = ../../assets/wallpapers/rafale.png;
}
