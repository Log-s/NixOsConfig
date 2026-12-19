{ pkgs, inputs, ... }:
let
  ext = inputs.nix-vscode-extensions.extensions.${pkgs.stdenv.hostPlatform.system};
in {
  programs.vscodium = {
    enable     = true;
    profiles.default = {
      extensions = [
        ext.open-vsx.ms-python.python
        ext.open-vsx.ms-sarifvscode.sarif-viewer
        ext.open-vsx.catppuccin.catppuccin-vsc
        ext.vscode-marketplace.yassh.copy-with-line-numbers
      ];
      userSettings = {
        "editor.fontFamily"        = "'JetBrainsMono Nerd Font', monospace";
        "editor.fontSize"          = 13;
        "editor.fontLigatures"     = true;
        "editor.formatOnSave"      = true;
        "editor.minimap.enabled"   = false;
        "workbench.colorTheme"     = "Catppuccin Frappé";
        "telemetry.telemetryLevel" = "off";
        "workbench.startupEditor"  = "none";
        "explorer.confirmDelete"   = "false";
      };
    };
  };
}
