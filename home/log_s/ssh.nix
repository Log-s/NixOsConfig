{ ... }: {
  programs.ssh = {
    enable = true;
    # Don't emit home-manager's legacy `Host *` defaults; OpenSSH's own apply.
    enableDefaultConfig = false;

    # Hand-edited, unmanaged file for on-the-fly hosts. Included at the top of
    # the generated config, so its entries win over the ones below (ssh uses
    # the first value it sees). A missing file is silently ignored.
    includes = [ "~/.ssh/config.local" ];

    settings."github.com" = {
      User         = "git";
      IdentityFile = "~/.ssh/id_ed25519";
    };
  };
}
