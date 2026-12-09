{ pkgs, config, ... }: {
  # adw-gtk3 is the GTK theme noctalia's gtk3/gtk4 templates recolour
  # (enabled in modules/features/noctalia/config.toml).
  gtk = {
    enable = true;
    theme = {
      name    = "adw-gtk3-dark";
      package = pkgs.adw-gtk3;
    };
    iconTheme = {
      name    = "Adwaita";
      package = pkgs.adwaita-icon-theme;
    };
  };

  # Persist the theme and dark preference through dconf so apps that read
  # GSettings directly (e.g. Nautilus) pick it up without noctalia running.
  dconf.settings = {
    "org/gnome/desktop/interface" = {
      gtk-theme    = "adw-gtk3-dark";
      icon-theme   = "Adwaita";
      color-scheme = "prefer-dark";
    };
  };

  # Noctalia handles GTK4 theming via its gtk4 template, so home-manager
  # must not force the GTK3 theme onto GTK4.
  gtk.gtk4.theme = null;

  # Qt: installs qt5ct + qt6ct, sets QT_QPA_PLATFORMTHEME=qt5ct (nixpkgs'
  # qt6ct plugin answers to that key too, so Qt6 apps load it as well), and
  # points both at the palettes noctalia's qt template writes — no need to
  # open qt6ct by hand. The .conf files are read-only: edit here, not in
  # the qt5ct/qt6ct GUIs.
  qt = let
    appearance = qtct: {
      Appearance = {
        color_scheme_path = "${config.xdg.configHome}/${qtct}/colors/noctalia.conf";
        custom_palette    = true;
        icon_theme        = "Adwaita";
        style             = "Fusion";
        standard_dialogs  = "default";
      };
    };
  in {
    enable = true;
    platformTheme.name = "qtct";
    qt5ctSettings = appearance "qt5ct";
    qt6ctSettings = appearance "qt6ct";
  };

  home.packages = [ pkgs.nwg-look ];
}
