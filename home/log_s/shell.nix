{ ... }: {
  programs.zsh = {
    enable = true;
    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;
    oh-my-zsh = {
      enable = true;
      theme = "robbyrussell";
      plugins = [ "git" ];
    };
    shellAliases = {
      ls  = "lsd";
      la  = "lsd -A";
      ll  = "lsd -al";
      tmp = "cd ~/Downloads";
    };
  };

  # Keybinds (Ctrl+R/Ctrl+T/Alt+C) and completion, sourced into zsh.
  programs.fzf.enable = true;

  home.sessionVariables = {
    EDITOR = "vim";
    GOPATH = "$HOME/Tools/go";
  };
  home.sessionPath = [
    "$HOME/.cargo/bin"
    "$HOME/.local/bin"
    "$HOME/Tools/go/bin"
  ];
}
