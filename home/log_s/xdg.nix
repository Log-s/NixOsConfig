{ config, lib, ... }: {
  # Redirect all XDG user dirs except Downloads and Documents to $HOME itself
  # so xdg-user-dirs-update stops re-creating Desktop, Music, Pictures, etc.
  xdg.userDirs = {
    enable              = true;
    createDirectories   = true;
    setSessionVariables = false;
    desktop    = "${config.home.homeDirectory}";
    documents  = "${config.home.homeDirectory}/Documents";
    download   = "${config.home.homeDirectory}/Downloads";
    music      = "${config.home.homeDirectory}";
    pictures   = "${config.home.homeDirectory}";
    publicShare = "${config.home.homeDirectory}";
    templates  = "${config.home.homeDirectory}";
    videos     = "${config.home.homeDirectory}";
  };

  # Remove the stale XDG directories on first activation.
  # Uses rmdir (not rm -rf) so it only removes them if they are empty —
  # no data loss risk.
  home.activation.cleanHomeDir = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    for d in Desktop Music Pictures Videos Templates "Public" Projects; do
      dir="$HOME/$d"
      if [ -d "$dir" ]; then
        $DRY_RUN_CMD rmdir --ignore-fail-on-non-empty "$dir"
      fi
    done
  '';
}
