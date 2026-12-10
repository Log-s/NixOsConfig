{ self, pkgs, lib, ... }: {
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

  # Deploy wallpapers into the directory noctalia watches (read-only store
  # symlinks, which is fine for display). The default one is set by
  # [wallpaper.default] in config.toml; the others are pickable in the GUI.
  home.file = lib.mapAttrs' (name: _: lib.nameValuePair
    "Pictures/Wallpapers/${name}" { source = ../../assets/wallpapers + "/${name}"; })
    (builtins.readDir ../../assets/wallpapers);
}
