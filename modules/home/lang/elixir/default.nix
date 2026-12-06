{
  lib,
  config,
  inputs,
  pkgs,
  ...
}:

let
  cfg = config.delta.lang.elixir;
in
{
  options.delta.lang.elixir = {
    enable = lib.mkEnableOption "Elixir Language support";
  };

  config = lib.mkIf cfg.enable {
    home.packages =
      with pkgs;
      [
        postgresql
        beamPackages.elixir
        beamPackages.erlang
        inputs.expert-lsp.packages.${stdenv.hostPlatform.system}.expert
      ]
      ++ lib.optional stdenv.hostPlatform.isLinux inotify-tools
      ++ lib.optional stdenv.hostPlatform.isDarwin terminal-notifier;

    home.sessionVariables = {
      ERL_AFLAGS = "-kernel shell_history enabled";
    };

    home.file.".iex.exs".text = /* elixir */ ''
      IEx.configure(
              default_prompt:
                "#{IO.ANSI.magenta} #{IO.ANSI.reset}(%counter) |",
              continuation_prompt:
                "#{IO.ANSI.magenta} #{IO.ANSI.reset}(.) |"
            )
    '';

    programs.git.ignores = [
      ".lexical"
      ".expert"
      "scratchpad.ex"
      ".elixir-ls"
    ];

    programs.zsh.shellAliases = {
      m = "iex -S mix";
      ms = "iex -S mix phx.server";
      mdg = "mix deps.get";
      mdc = "mix deps.clean --all";
    };

    xdg.configFile."nvim/lsp/expert.lua".text = /* lua */ ''
      return {
        cmd = { 'expert', '--stdio' },
        filetypes = { 'elixir', 'eelixir', 'heex', 'surface' },
        root_markers = { '.mix.exs', '.git'}
      }
    '';

    programs.neovim.initLua = /* lua */ ''
      vim.lsp.enable('expert')
    '';
  };
}
