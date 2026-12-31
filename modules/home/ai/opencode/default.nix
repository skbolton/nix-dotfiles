{
  lib,
  config,
  pkgs,
  ...
}:
let
  cfg = config.delta.ai.opencode;
in
{
  options.delta.ai.opencode = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = config.delta.ai.enable;
      description = "Whether to enable opencode";
    };
    zionlab_base_url = lib.mkOption {
      type = lib.types.str;
      default = "https://zai.zionlab.online";
    };
    mcp = lib.mkOption {
      type = lib.types.attrsOf lib.types.unspecified;
      default = { };
    };
    agent = lib.mkOption {
      type = lib.types.attrsOf (
        lib.types.submodule {
          options = {
            mode = lib.mkOption {
              type = lib.types.enum [
                "primary"
                "subagent"
              ];
            };
            model = lib.mkOption {
              type = lib.types.str;
            };
            prompt = lib.mkOption {
              type = lib.types.str;
              default = "";
            };
            description = lib.mkOption {
              type = lib.types.str;
              default = "";
            };
            tools = lib.mkOption {
              type = lib.types.submodule {
                options = {
                  write = lib.mkOption {
                    type = lib.types.bool;
                    default = false;
                  };
                  edit = lib.mkOption {
                    type = lib.types.bool;
                    default = false;
                  };
                  bash = lib.mkOption {
                    type = lib.types.bool;
                    default = false;
                  };
                };
              };
              default = { };
            };
          };
        }
      );
      default = { };
    };
  };

  config = lib.mkIf cfg.enable {
    programs.opencode = {
      enable = true;
      package = pkgs.unstable.opencode;
      settings.update = "disable";
      settings.formatter = true;
      settings.default_agent = "dewey";
      context = ./GLOBAL_AGENTS.md;
      settings.mcp = cfg.mcp;
      settings.agents = cfg.agent // {
        build.disabled = true;
        plan.disabled = true;
        explore.disabled = true;
      };
      settings.permissions = [
        {
          action = "external_directory";
          resource = "*";
          effect = "ask";
        }
        {
          action = "external_directory";
          resource = "~/.config/opencode/**";
          effect = "allow";
        }
        {
          action = "edit";
          resource = "~/.config/opencode/**";
          effect = "ask";
        }
      ];
      settings.references.agents = {
        path = "~/c/nix-dotfiles/modules/home/ai/opencode/agents";
        description = "Where ai agents are defined in case improvements or modifications need to be made";
      };
      settings.providers.zionlab = {
        name = "Zionlab";
        package = "@opencode/ai/providers/openai-compatible";
        settings = {
          baseURL = cfg.zionlab_base_url + "/v1";
          headers = {
            CF-Access-Client-Secret = "{env:ZAIA_CLIENT_SECRET}";
            CF-Access-Client-Id = "{env:ZAIA_CLIENT_ID}";
          };
        };
        models = {
          "Delta" = {
            capabilities = {
              tools = true;
              input = [
                "text"
                "image"
              ];
              output = [ "text" ];
              reasoning = {
                supported = true;
                effort = [
                  "none"
                  "low"
                  "medium"
                  "high"
                  "max"
                ];
              };
            };
            settings = {
              reasoningEffort = "high";
            };
            cost.input = 0.02;
            cost.output = 0.10;
            limit.context = 1048320;
            limit.input = 1048320;
            limit.output = 384000;
          };
          "NemoChonk-Nano" = {
            modelID = "mistral-5-nano";
            capabilities = {
              tools = true;
              input = [
                "text"
                "image"
              ];
              output = [ "text" ];
              reasoning = {
                supported = true;
                effort = [
                  "low"
                  "high"
                  "max"
                ];
              };
            };
            settings = {
              reasoningEffort = "high";
            };
            cost.input = 0.042;
            cost.output = 0.12;
            limit.context = 1048576;
            limit.input = 1048576;
            limit.output = 262144;
          };
          "Qwen3.8-Flash-Next" = {
            capabilities = {
              tools = true;
              input = [
                "text"
                "image"
              ];
              output = [ "text" ];
              reasoning = {
                supported = true;
                effort = [
                  "none"
                  "low"
                  "medium"
                  "xhigh"
                ];
              };
            };
            settings = {
              reasoningEffort = "xhigh";
            };
            cost.input = 0;
            cost.output = 0;
            limit.context = 262144;
            limit.input = 262144;
            limit.output = 131027;
          };
        };
      };
      cli.keybinds = {
        "input.newline" = "return";
        "input.submit" = "ctrl+y";
      };
      cli.cursor.style = "line";
      cli.session.sidebar = "hide";
      cli.session.tps = true;
      cli.tabs.mode = "off";
    };

    programs.git.ignores = [ ".opencode" ];

    xdg.configFile."opencode/agents" = {
      source = ./agents;
      recursive = true;
    };

    xdg.configFile."opencode/commands" = {
      source = ./commands;
      recursive = true;
    };

    xdg.configFile."opencode/workflows" = {
      source = ./workflows;
      recursive = true;
    };
  };
}
