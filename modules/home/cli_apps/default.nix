{
  lib,
  config,
  pkgs,
  ...
}:

let
  cfg = config.delta.cli_apps;
in
{
  options.delta.cli_apps = {
    enable = lib.mkEnableOption "cli applications";
  };

  config = {
    home.packages = with pkgs; [
      unzip
      miller
      entr
      md-tangle
      dateutils
      devenv
      delta.fff
    ];

    programs.jq.enable = cfg.enable;
    programs.fd.enable = cfg.enable;

    programs.ripgrep = {
      enable = cfg.enable;
      arguments = [
        "--hidden"
        "-g"
        "\!.git"
        "--colors=match:bg:yellow"
        "--colors=match:fg:black"
      ];
    };

    programs.bat.enable = cfg.enable;

    programs.nnn = {
      enable = cfg.enable;
      package = pkgs.nnn.override ({
        withNerdIcons = true;
        extraMakeFlags = [ "O_NAMEFIRST=1" ];
      });
      bookmarks = {
        d = "~/Documents";
        o = "~/Downloads";
      };
      plugins = {
        mappings = {
          p = "preview-tui";
        };
        src = "${pkgs.nnn}/share/plugins";
      };
    };

    programs.direnv = {
      enable = cfg.enable;
      nix-direnv.enable = true;
      enableZshIntegration = true;
      stdlib = ''
        source_env_if_exists .envrc.private
      '';
    };

    programs.fzf = {
      enable = cfg.enable;
      enableZshIntegration = true;
      defaultCommand = "${pkgs.fd}/bin/fd --type f";
      fileWidget.command = "${pkgs.fd}/bin/fd --type f --hidden";
      fileWidget.options = [
        "--preview '${pkgs.bat}/bin/bat --color=always {}'"
        "--pointer ' '"
      ];
      changeDirWidget.command = "${pkgs.fd}/bin/fd --type d";
      changeDirWidget.options = [
        "--preview '${pkgs.eza}/bin/eza --tree --icons --color=always --level 3 --git-ignore {}'"
        "--pointer ' '"
      ];
      historyWidget.options = [ "--pointer ' '" ];
      defaultOptions = [
        "--reverse"
        "--ansi"
        "--pointer '▌'"
      ];
    };

    programs.skim = {
      enable = cfg.enable;
      enableZshIntegration = false;
      defaultCommand = "${pkgs.fd}/bin/fd --type f --exclude '.git'";
      changeDirWidgetCommand = "${pkgs.fd}/bin/fd --type d";
      fileWidgetCommand = "${pkgs.fd}/bin/fd --type f";
      defaultOptions = [
        "--reverse"
        "--ansi"
      ];
    };

    programs.eza = {
      enable = cfg.enable;
      icons = "auto";
      extraOptions = [
        "--group-directories-first"
        "--header"
      ];
      git = true;
    };

    programs.btop = {
      enable = cfg.enable;
      settings = {
        vim_keys = true;
      };
    };
  };
}
