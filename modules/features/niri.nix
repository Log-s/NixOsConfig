{ self, inputs, ... }: {
  flake.nixosModules.niri = { pkgs, lib, config, ... }: {
    programs.niri = {
      enable = true;
      package = self.packages.${pkgs.stdenv.hostPlatform.system}.myNiri;
    };

    # Expose the generated config at ~/.config/niri/config.kdl. niri itself
    # reads the store copy (the wrapper sets NIRI_CONFIG), but other tools
    # read the user config:
    #   - noctalia's niri template and nwg-displays check it for their
    #     include line (already present, see extraConfig below), and
    #     nwg-displays reloads niri from it;
    #   - noctalia's keybind-cheatsheet plugin parses its binds.
    # wrapper-modules quotes every node name and property key ("binds",
    # "Mod+H", "hotkey-overlay-title"=…); niri accepts that, but the
    # cheatsheet's parser only matches bare identifiers. So the linked copy
    # has those quotes stripped — string values are left alone — and is
    # re-validated with niri so a bad rewrite fails the build.
    home-manager.users.log_s.xdg.configFile."niri/config.kdl".source =
      pkgs.runCommand "niri-user-config.kdl" { } ''
        ${pkgs.gnused}/bin/sed -E \
          -e 's/^([[:space:]]*)"([^"]+)"/\1\2/' \
          -e 's/ "([A-Za-z][A-Za-z0-9-]*)"=/ \1=/g' \
          ${config.programs.niri.package}/niri-config.kdl > $out
        ${lib.getExe pkgs.niri} validate -c $out
      '';
  };

  perSystem = { pkgs, lib, self', ... }: let
    noctalia = lib.getExe self'.packages.myNoctalia;

    # wrapper-modules bind forms: `none` is an action without arguments;
    # `bind`/`locked` attach node properties to the bind.
    none = _: {};
    bind = title: action: _: {
      props.hotkey-overlay-title = title;
      content = action;
    };
    locked = title: action: _: {
      props = { hotkey-overlay-title = title; allow-when-locked = true; };
      content = action;
    };
    confirm = title: text: cmd:
      "${pkgs.zenity}/bin/zenity --question --title='${title}' --text='${text}' --default-cancel && ${cmd}";

    # Workspaces 1-9 on the AZERTY number row (unshifted keysyms).
    azertyDigits = [ "ampersand" "eacute" "quotedbl" "apostrophe" "parenleft"
                     "minus" "egrave" "underscore" "ccedilla" ];
    workspaceBinds = lib.listToAttrs (lib.concatLists (lib.imap1 (n: key: [
      (lib.nameValuePair "Mod+${key}"
        (bind "Focus workspace ${toString n}" { focus-workspace = n; }))
      (lib.nameValuePair "Mod+Shift+${key}"
        (bind "Move column to workspace ${toString n}" { move-column-to-workspace = n; }))
    ]) azertyDigits));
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

        # Every bind carries a hotkey-overlay-title: it labels the bind in
        # niri's hotkey overlay and in noctalia's keybind cheatsheet.
        binds = workspaceBinds // {
          # Focus navigation
          "Mod+H" = bind "Focus column left"  { focus-column-left = none; };
          "Mod+L" = bind "Focus column right" { focus-column-right = none; };
          "Mod+K" = bind "Focus window up"    { focus-window-up = none; };
          "Mod+J" = bind "Focus window down"  { focus-window-down = none; };

          # Monitor focus
          "Mod+M" = bind "Focus monitor right" { focus-monitor-right = none; };
          "Mod+G" = bind "Focus monitor left"  { focus-monitor-left = none; };

          # Move windows
          "Mod+Shift+H" = bind "Move column left"  { move-column-left = none; };
          "Mod+Shift+L" = bind "Move column right" { move-column-right = none; };
          "Mod+Shift+K" = bind "Move window up"    { move-window-up-or-to-workspace-up = none; };
          "Mod+Shift+J" = bind "Move window down"  { move-window-down-or-to-workspace-down = none; };

          # Move window to monitor
          "Mod+Shift+M" = bind "Move column to monitor right" { move-column-to-monitor-right = none; };
          "Mod+Shift+G" = bind "Move column to monitor left"  { move-column-to-monitor-left = none; };

          # Workspaces (number row: see workspaceBinds)
          "Mod+Ctrl+J" = bind "Focus workspace down" { focus-workspace-down = none; };
          "Mod+Ctrl+K" = bind "Focus workspace up"   { focus-workspace-up = none; };

          # Layout & resize
          "Mod+R"       = bind "Cycle column width"         { switch-preset-column-width = none; };
          "Mod+Alt+H"   = bind "Shrink column"              { set-column-width = "-10%"; };
          "Mod+Alt+L"   = bind "Grow column"                { set-column-width = "+10%"; };
          "Mod+Alt+K"   = bind "Shrink window"              { set-window-height = "-10%"; };
          "Mod+Alt+J"   = bind "Grow window"                { set-window-height = "+10%"; };
          "Mod+F"       = bind "Fullscreen window"          { fullscreen-window = none; };
          "Mod+Shift+F" = bind "Maximize column"            { maximize-column = none; };
          "Mod+E"       = bind "Expel window from column"   { expel-window-from-column = none; };
          "Mod+Shift+E" = bind "Consume window into column" { consume-window-into-column = none; };

          # Floating
          "Mod+V"           = bind "Toggle floating"                  { toggle-window-floating = none; };
          "Mod+Shift+Space" = bind "Switch focus floating/tiling"     { switch-focus-between-floating-and-tiling = none; };

          # Launch
          "Mod+Return"       = bind "Terminal"     { spawn-sh = lib.getExe pkgs.alacritty; };
          "Mod+Shift+Return" = bind "Firefox"      { spawn-sh = lib.getExe pkgs.firefox; };
          "Mod+Shift+N"      = bind "File manager" { spawn-sh = lib.getExe pkgs.nautilus; };
          "Mod+Space"        = bind "Launcher"     { spawn-sh = "${noctalia} msg panel-toggle launcher"; };

          # Noctalia
          "Mod+C"           = bind "Noctalia settings"  { spawn-sh = "${noctalia} msg settings-toggle"; };
          "Mod+Shift+comma" = bind "Keybind cheatsheet" { spawn-sh = "${noctalia} msg panel-toggle kenn/keybind-cheatsheet:cheatsheet"; };

          # Overview
          "Mod+A" = bind "Toggle overview" { toggle-overview = none; };

          # Session
          "Mod+Shift+Q" = bind "Close window"  { close-window = none; };
          "Mod+Tab"     = bind "Window switcher" { spawn-sh = "${noctalia} msg window-switcher"; };
          "Mod+Escape"  = bind "Lock screen"   { spawn-sh = "${noctalia} msg session lock"; };
          "Mod+Shift+S" = bind "Suspend"   { spawn-sh = confirm "Suspend" "Suspend the system?" "systemctl suspend"; };
          "Mod+Shift+P" = bind "Power off" { spawn-sh = confirm "Power off" "Shut down the system?" "systemctl poweroff"; };
          "Mod+Shift+B" = bind "Reboot"    { spawn-sh = confirm "Reboot" "Reboot the system?" "systemctl reboot"; };
          "Mod+Shift+X" = bind "Quit niri" { quit = none; };

          # Screen freeze
          "Mod+Z" = bind "Freeze screen (wl-present)" { spawn-sh = "${pkgs.wl-mirror}/bin/wl-present toggle-freeze"; };

          # Screenshots
          "Print"      = bind "Screenshot (region)" { screenshot = none; };
          "Ctrl+Print" = bind "Screenshot screen"   { screenshot-screen = none; };
          "Alt+Print"  = bind "Screenshot window"   { screenshot-window = none; };

          # Media keys keep working on the lock screen
          "XF86AudioRaiseVolume"  = locked "Volume up"       { spawn-sh = "${noctalia} msg volume-up"; };
          "XF86AudioLowerVolume"  = locked "Volume down"     { spawn-sh = "${noctalia} msg volume-down"; };
          "XF86AudioMute"         = locked "Mute"            { spawn-sh = "${noctalia} msg volume-mute"; };
          "XF86AudioMicMute"      = locked "Mute microphone" { spawn-sh = "${noctalia} msg mic-mute"; };
          "XF86MonBrightnessUp"   = locked "Brightness up"   { spawn-sh = "${noctalia} msg brightness-up"; };
          "XF86MonBrightnessDown" = locked "Brightness down" { spawn-sh = "${noctalia} msg brightness-down"; };
        };
      };
    };
  };
}
