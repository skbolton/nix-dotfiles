{
  lib,
  config,
  pkgs,
  ...
}:

let
  cfg = config.delta.tmux;
in
{
  options.delta.tmux = {
    enable = lib.mkEnableOption "tmux";
    extraConfig = lib.mkOption {
      type = lib.types.lines;
      description = "Extra lines to add at the end of tmux config";
      default = "";
    };
  };

  config = lib.mkIf cfg.enable {
    programs.zsh = {
      shellAliases = {
        mux = "${pkgs.tmux}/bin/tmux";
        muxa = "${pkgs.tmux}/bin/tmux a";
        muxk = "${pkgs.tmux}/bin/tmux kill-server";
      };
    };

    programs.git.ignores = [ ".steve-smug.yml" ];

    home.packages = [
      pkgs.unstable.smug
      pkgs.delta.rally
      pkgs.delta.gft
      pkgs.delta.tmux-file-paths
      pkgs.imagemagick
      pkgs.delta.fman
    ];

    programs.tmux = {
      enable = true;
      baseIndex = 1;
      escapeTime = 0;
      historyLimit = 10000;
      keyMode = "vi";
      mouse = true;

      plugins = with pkgs.tmuxPlugins; [
        vim-tmux-navigator
        {
          plugin = jump;
          extraConfig = ''
            set -g @jump-key '='
          '';
        }
        tmux-fzf
        {
          plugin = fuzzback;
          extraConfig = ''
            set -g @fuzzback-popup 1
            set -g @fuzzback-popup-size '90%'
            set -g @fuzzback-fzf-colors '${
              lib.strings.concatStringsSep "," (
                lib.attrsets.mapAttrsToList (name: value: name + ":" + value) config.programs.fzf.colors
              )
            }'
          '';
        }
      ];
      terminal = "tmux-256color";

      extraConfig = ''
        set -g default-command $SHELL
        set -g allow-passthrough on
        set -ga update-environment TERM
        set -ga update-environment TERM_PROGRAM
        set -ga update-environment FZF_DEFAULT_OPTS
        set -ga update-environment LS_COLORS
        set -ga update-environment BAT_THEME
        set -gw xterm-keys on
        set -g focus-events on
        set -as terminal-features ',xterm*:RGB'
        set -g status-interval 5
        set set-clipboard on
        set -g pane-base-index 1
        set -g automatic-rename off
        set -g renumber-windows
        set -g clock-mode-style 24

        source ~/.config/tmux/bindings.tmux
        source "~/.config/tmux/statusline.tmux"

        ${cfg.extraConfig}
      '';
    };

    xdg.configFile."tmux/bindings.tmux".text = ''
      #######################################################################
      # General
      #######################################################################
      bind ! switch-client -T kill
      bind -T kill S kill-server
      bind -T kill s kill-session
      bind -n S-Up set-option status
      bind -n S-Down set-option status
      bind Escape copy-mode
      bind-key p paste-buffer
      bind-key -T copy-mode-vi v send-keys -X begin-selection
      bind-key -T copy-mode-vi V send-keys -X select-line
      bind-key -T copy-mode-vi y send-keys -X copy-selection \; send-keys -X cancel
      bind-key -T copy-mode-vi C-y send-keys -X rectangle-toggle
      bind-key -T copy-mode-vi Escape send-keys -X cancel
      bind-key C-r choose-buffer

      #######################################################################
      # Panes
      #######################################################################
      bind | split-window -h -l 33%
      bind - split-window -v -l 33%
      bind H resize-pane -L 10
      bind J resize-pane -D 10
      bind K resize-pane -U 10
      bind L resize-pane -R 10
      bind o kill-pane -a

      #######################################################################
      # Windows
      #######################################################################
      bind -n S-Left previous-window
      bind -n S-Right next-window
      bind h previous-window
      bind l next-window
      bind > display-popup -E -w 50% -h 50%

      #######################################################################
      # Clients
      #######################################################################
      bind j switch-client -p
      bind k switch-client -n
      bind BSpace switch-client -l
      bind C-d switch-client -t Delta
      bind C-h new-window -n  dijo

      #######################################################################
      # Tasks
      #######################################################################
      bind s neww -n '󰈽' ${pkgs.delta.rally}/bin/rally.sh pick
      bind e run-shell -b 'tmux send-keys -t #{pane_id} -l "$(${pkgs.delta.fff}/bin/fff --quote)"'
      bind C-l split-window -h -l 120 zk log
      bind C-h split-window -h -l 150 fman

      #######################################################################
      # Layers
      #######################################################################
      bind g switch-client -T git
      bind -T git x split-window -h -l 100 \; send-keys '${pkgs.gh}/bin/gh pr checks' C-m
      bind -T git ? split-window -h -l 100 \; send-keys '${pkgs.gh}/bin/gh' C-m
      bind -T git ! split-window -h -l 100 '${pkgs.gh}/bin/gh pr view --web'
      bind -T git t split-window -h 'clickup.sh'

      # WINDOW LAYER
      # keep the default w key available somewhere
      bind W choose-tree -Zw

      bind w switch-client -T window
      bind -T window j split-window -v -c '#{pane_current_path}'
      bind -T window k split-window -v -b -c '#{pane_current_path}'
      bind -T window h split-window -h -b -c '#{pane_current_path}'
      bind -T window l split-window -h -c '#{pane_current_path}'

      bind -T window Left swap-pane -d -t '{left-of}'
      bind -T window Up swap-pane -d -t '{up-of}'
      bind -T window Right swap-pane -d -t'{right-of}'
      bind -T window Down swap-pane -d -t '{down-of}'

      bind -T window s setw synchronize-panes\; display-message "synchronize-panes is now #{?pane_synchronized,on,off}"
    '';

    xdg.configFile.smug = {
      source = ./smug;
      recursive = true;
    };
  };
}
