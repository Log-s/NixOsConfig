{ self, inputs, ... }: {
  flake.nixosModules.niri = { pkgs, lib, config, ... }: {
    programs.niri = {
      enable = true;
      package = self.packages.${pkgs.stdenv.hostPlatform.system}.myNiri;
    };

    # Expose the generated config at ~/.config/niri/config.kdl. niri itself
    # reads the store copy (the wrapper sets NIRI_CONFIG), but noctalia's niri
    # template and nwg-displays both look for the user config to check that
    # their include line is present, and nwg-displays reloads niri from it.
    # Both find their include already there (see extraConfig below), so
    # neither needs to write to this read-only symlink.
    home-manager.users.log_s.xdg.configFile."niri/config.kdl".source =
      "${config.programs.niri.package}/niri-config.kdl";
  };

  perSystem = { pkgs, lib, self', ... }: let
    noctalia = lib.getExe self'.packages.myNoctalia;
  in {
    packages.myNiri = inputs.wrapper-modules.wrappers.niri.wrap {
      inherit pkgs;
      settings = {
        # noctalia is started by its home-manager systemd user service
        # (home/log_s/noctalia.nix), not spawn-at-startup, so it restarts
        # on crash and on config changes.

        xwayland-satellite.path = lib.getExe pkgs.xwayland-satellite;

        prefer-no-csd = _: {};

        input = {
          keyboard.xkb.layout = "fr";
          touchpad = {
            tap = _: {};
            natural-scroll = _: {};
          };
        };

        cursor.hide-after-inactive-ms = 3000;

        layout = {
          gaps = 8;
          border = {
            width = 2;
            active-color = "#89b4fa";
            inactive-color = "#45475a";
          };
          preset-column-widths = [
            { proportion = 0.33333; }
            { proportion = 0.5; }
            { proportion = 0.66667; }
          ];
          default-column-width.proportion = 0.5;
          focus-ring.off = _: {};
        };

        window-rules = [
          {
            geometry-corner-radius = 10;
            clip-to-geometry = true;
          }
          # Noctalia's settings window floats (upstream-recommended rule).
          {
            matches = [ { app-id = "dev.noctalia.Noctalia"; } ];
            open-floating = true;
            default-column-width.fixed = 1080;
            default-window-height.fixed = 920;
          }
        ];

        # Blurred wallpaper copy in the overview backdrop. Only has an effect
        # once noctalia's [niri/backdrop] section is enabled in config.toml.
        layer-rules = [{
          matches = [ { namespace = "^noctalia-backdrop"; } ];
          place-within-backdrop = true;
        }];

        debug.honor-xdg-activation-with-invalid-serial = _: {};

        # Runtime-generated files, included last so they override the
        # defaults above. Raw KDL rather than extraSettings so the lines stay
        # unquoted: the tools that write these files grep config.kdl for a
        # bare `include ... "<file>"` and would otherwise append their own.
        #   noctalia.kdl — border/focus-ring colours from the wallpaper palette
        #                  (noctalia's built-in niri template)
        #   monitor.kdl  — output layout written by nwg-displays
        # optional=true keeps niri starting before either file exists.
        extraConfig = ''
          include optional=true "/home/log_s/.config/niri/noctalia.kdl"
          include optional=true "/home/log_s/.config/niri/monitor.kdl"
        '';

        binds = {
          # Focus navigation
          "Mod+H".focus-column-left = _: {};
          "Mod+L".focus-column-right = _: {};
          "Mod+K".focus-window-up = _: {};
          "Mod+J".focus-window-down = _: {};

          # Monitor focus
          "Mod+M".focus-monitor-right = _: {};
          "Mod+G".focus-monitor-left = _: {};

          # Move windows
          "Mod+Shift+H".move-column-left = _: {};
          "Mod+Shift+L".move-column-right = _: {};
          "Mod+Shift+K".move-window-up-or-to-workspace-up = _: {};
          "Mod+Shift+J".move-window-down-or-to-workspace-down = _: {};

          # Move window to monitor
          "Mod+Shift+M".move-column-to-monitor-right = _: {};
          "Mod+Shift+G".move-column-to-monitor-left = _: {};

          # Workspaces — AZERTY unshifted number row
          "Mod+ampersand".focus-workspace = 1;
          "Mod+eacute".focus-workspace = 2;
          "Mod+quotedbl".focus-workspace = 3;
          "Mod+apostrophe".focus-workspace = 4;
          "Mod+parenleft".focus-workspace = 5;
          "Mod+minus".focus-workspace = 6;
          "Mod+egrave".focus-workspace = 7;
          "Mod+underscore".focus-workspace = 8;
          "Mod+ccedilla".focus-workspace = 9;

          "Mod+Shift+ampersand".move-column-to-workspace = 1;
          "Mod+Shift+eacute".move-column-to-workspace = 2;
          "Mod+Shift+quotedbl".move-column-to-workspace = 3;
          "Mod+Shift+apostrophe".move-column-to-workspace = 4;
          "Mod+Shift+parenleft".move-column-to-workspace = 5;
          "Mod+Shift+minus".move-column-to-workspace = 6;
          "Mod+Shift+egrave".move-column-to-workspace = 7;
          "Mod+Shift+underscore".move-column-to-workspace = 8;
          "Mod+Shift+ccedilla".move-column-to-workspace = 9;

          "Mod+Ctrl+J".focus-workspace-down = _: {};
          "Mod+Ctrl+K".focus-workspace-up = _: {};

          # Layout & resize
          "Mod+R".switch-preset-column-width = _: {};
          "Mod+Alt+H".set-column-width = "-10%";
          "Mod+Alt+L".set-column-width = "+10%";
          "Mod+Alt+K".set-window-height = "-10%";
          "Mod+Alt+J".set-window-height = "+10%";
          "Mod+F".fullscreen-window = _: {};
          "Mod+Shift+F".maximize-column = _: {};
          "Mod+E".expel-window-from-column = _: {};
          "Mod+Shift+E".consume-window-into-column = _: {};

          # Floating
          "Mod+V".toggle-window-floating = _: {};
          "Mod+Shift+Space".switch-focus-between-floating-and-tiling = _: {};

          # Launch
          "Mod+Return".spawn-sh = lib.getExe pkgs.alacritty;
          "Mod+Shift+Return".spawn-sh = lib.getExe pkgs.firefox;
          "Mod+Shift+N".spawn-sh = lib.getExe pkgs.nautilus;
          "Mod+Space".spawn-sh = "${noctalia} msg panel-toggle launcher";

          # Noctalia
          "Mod+C".spawn-sh = "${noctalia} msg settings-toggle";

          # Overview
          "Mod+A".toggle-overview = _: {};

          # Session
          "Mod+Shift+Q".close-window = _: {};
          "Mod+Tab".spawn-sh = "${noctalia} msg window-switcher";
          "Mod+Escape".spawn-sh = "${noctalia} msg lock";
          "Mod+Shift+S".spawn-sh = "${pkgs.zenity}/bin/zenity --question --title='Suspend' --text='Suspend the system?' --default-cancel && systemctl suspend";
          "Mod+Shift+P".spawn-sh = "${pkgs.zenity}/bin/zenity --question --title='Power off' --text='Shut down the system?' --default-cancel && systemctl poweroff";
          "Mod+Shift+B".spawn-sh = "${pkgs.zenity}/bin/zenity --question --title='Reboot' --text='Reboot the system?' --default-cancel && systemctl reboot";
          "Mod+Shift+X".quit = _: {};

          # Screen freeze
          "Mod+Z".spawn-sh = "${pkgs.wl-mirror}/bin/wl-present toggle-freeze";

          # Screenshots
          "Print".screenshot = _: {};
          "Ctrl+Print".screenshot-screen = _: {};
          "Alt+Print".screenshot-window = _: {};

          # Media keys keep working on the lock screen
          "XF86AudioRaiseVolume" = _: {
            props.allow-when-locked = true;
            content.spawn-sh = "${noctalia} msg volume-up";
          };
          "XF86AudioLowerVolume" = _: {
            props.allow-when-locked = true;
            content.spawn-sh = "${noctalia} msg volume-down";
          };
          "XF86AudioMute" = _: {
            props.allow-when-locked = true;
            content.spawn-sh = "${noctalia} msg volume-mute";
          };
          "XF86AudioMicMute" = _: {
            props.allow-when-locked = true;
            content.spawn-sh = "${noctalia} msg mic-mute";
          };
          "XF86MonBrightnessUp" = _: {
            props.allow-when-locked = true;
            content.spawn-sh = "${noctalia} msg brightness-up";
          };
          "XF86MonBrightnessDown" = _: {
            props.allow-when-locked = true;
            content.spawn-sh = "${noctalia} msg brightness-down";
          };
        };
      };
    };
  };
}
