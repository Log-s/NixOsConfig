{ ... }: {
  programs.ssh = {
    enable = true;
    # Don't emit home-manager's legacy `Host *` defaults; OpenSSH's own apply.
    enableDefaultConfig = false;

    settings."github.com" = {
      User         = "git";
      IdentityFile = "~/.ssh/id_ed25519";
    };
  };
}
