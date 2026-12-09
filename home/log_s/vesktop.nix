{ lib, pkgs, ... }: let
  # Enable the theme noctalia's `discord` community template writes
  # (~/.config/vesktop/themes/noctalia.theme.css). Vencord's settings.json is
  # rewritten by Vesktop at runtime, so it can't be a home.file symlink (and
  # home-manager's programs.vesktop would make it one) — merge just this key
  # with jq instead, leaving everything else in the file alone.
  enableNoctaliaTheme = pkgs.writeShellScript "vesktop-enable-noctalia-theme" ''
    set -euo pipefail
    config="$HOME/.config/vesktop/settings/settings.json"
    mkdir -p "$(dirname "$config")"
    [ -s "$config" ] || echo '{}' > "$config"
    tmp=$(mktemp "$config.XXXXXX")
    trap 'rm -f "$tmp"' EXIT
    ${lib.getExe pkgs.jq} '.enabledThemes = ((.enabledThemes // []) + ["noctalia.theme.css"] | unique)' \
      "$config" > "$tmp"
    mv "$tmp" "$config"
  '';
in {
  home.activation.vesktopNoctaliaTheme = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    $DRY_RUN_CMD ${enableNoctaliaTheme}
  '';
}
