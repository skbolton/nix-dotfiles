{
  lib,
  config,
  pkgs,
  inputs,
  system,
  ...
}:

let
  cfg = config.delta.desktop.wayland.hyprland;
  # Handy's flake omits sqlite from buildInputs, which nixpkgs 26.11 no longer propagates.
  handy = inputs.handy.packages.${system}.handy.overrideAttrs (old: {
    buildInputs = (old.buildInputs or [ ]) ++ [ pkgs.sqlite ];
  });
in
{
  options.delta.desktop.wayland.hyprland = {
    enable = lib.mkEnableOption "hyprland";

    autostart = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "List of applications to start at hyprland startup";
    };
  };

  config = lib.mkIf cfg.enable {

    home.packages = with pkgs; [
      wl-clipboard
      grim
      slurp
      grimblast
      libnotify
      handy
      wtype
      wofi
    ];

    wayland.windowManager.hyprland = {
      enable = true;
      xwayland.enable = true;
      systemd.enableXdgAutostart = true;
      # TODO: update to lua api
      configType = "hyprlang";
      settings = {
        exec-once = [
          "hyprctl setcursor Bibata-Modern-Ice 22"
          "[workspace 2 silent] firefox"
          "kitty"
        ]
        ++ cfg.autostart;

        workspace = lib.lists.flatten (
          map (m: map (w: "${w}, monitor:${m.name}") (m.workspaces)) (config.monitors)
        );

        env = [ "XCURSOR_SIZE,24" ];

        general = {
          gaps_in = 2;
          gaps_out = 6;
          border_size = 2;
          layout = "master";
          resize_on_border = true;
        };

        dwindle = {
          preserve_split = true;
          # single_window_aspect_ratio = "5 3";
        };

        master = {
          orientation = "right";
          mfact = 0.70;
        };

        decoration = {
          rounding = 5;
          blur = {
            enabled = true;
            size = 3;
            passes = 1;
            new_optimizations = true;
          };
          shadow = {
            enabled = false;
            range = 4;
            render_power = 3;
          };
        };

        misc = {
          disable_hyprland_logo = true;
          disable_splash_rendering = true;
        };

        xwayland = {
          force_zero_scaling = true;
        };

        input = {
          kb_layout = "us";
          kb_variant = config.keyboard.variant;
          kb_options = config.keyboard.options;
          sensitivity = 0.15;
          repeat_rate = 50;
          follow_mouse = 1;
          touchpad = {
            natural_scroll = true;
            drag_lock = true;
          };
        };

        gesture = [
          "3, horizontal, workspace"
        ];

        device = [
          {
            name = "getech-huge-trackball-1";
            "scroll_method" = "on_button_down";
            "scroll_button" = 279;
            "natural_scroll" = true;
          }
          {
            name = "ploopy-corporation-ploopy-adept-trackball-mouse";
            sensitivity = "-0.5";
            natural_scroll = true;
          }
        ];

        monitor = map (
          m:
          let
            resolution = "${toString m.width}x${toString m.height}@${toString m.refreshRate}";
            position = "${toString m.x}x${toString m.y}";
          in
          "${m.name},${if m.enabled then "${resolution},${position},${toString m.scale}" else "disable"}"
        ) (config.monitors);

        animations = {
          enabled = true;
          bezier = [
            "overshot,0.05,0.9,0.1,1.1"
            "overshot,0.13,0.99,0.29,1.0"
          ];
          animation = [
            "windows,1,7,overshot,slide"
            "border,1,10,default"
            "fade,1,10,default"
            "workspaces,1,7,overshot,slide"
          ];
        };

        windowrule = [
          {
            name = "kitty";
            match.class = "kitty";
            workspace = 1;
          }
          {
            name = "firefox popup";
            match.title = "^(Mozilla Firefox)(.*)$";
            workspace = 2;
          }
          {
            name = "firefox";
            match.class = "firefox";
            workspace = 2;
          }
          {
            name = "firefox sharing indicator";
            match.title = "(Firefox — Sharing Indicator)";
            float = "on";
          }
          {
            name = "galculator";
            match.title = "galculator";
            float = "on";
          }
          {
            name = "kitty-float";
            match.title = "kitty-float";
            float = "on";
          }
        ];

        "$mainMod" = "SUPER";
        bind = [
          "$mainMod, Return, exec, kitty"
          "$mainMod, w, killactive,"
          "$mainMod SHIFT, q, exit,"
          "$mainMod SHIFT, b, exec, ${pkgs.killall}/bin/killall -SIGUSR1 .waybar-wrapped"
          "$mainMod, f, fullscreen, 0"
          "$mainMod, m, fullscreen, 1"
          "$mainMod SHIFT, t, togglefloating,"
          "ALT, d, exec, wofi --show drun -I"
          "ALT, e, exec, wofi-emoji"
          "$mainMod SHIFT ALT, 0, exec, handy --toggle-transcription"

          "$mainMod, r, exec, kitty --title='kitty-float' --override initial_window_width=100c --override initial_window_height=1c --hold"
          "$mainMod CTRL, r, exec, kitty --title='kitty-float' --override initial_window_width=100c --override initial_window_height=40c --hold"
          "$mainMod, o, exec, kitty --title='kitty-float' --override initial_window_width=150c --override initial_window_height=42c zsh -ic 'zk edit --interactive'"
          "$mainMod, e, exec, kitty --title='kitty-float' --override initial_window_width=80c --override initial_window_height=20c qke"

          "$mainMod, n, exec, nautilus"
          "$mainMod, s, togglespecialworkspace, notes"
          "$mainMod SHIFT, S, movetoworkspace, special:notes"
          "$mainMod CTRL, t, togglespecialworkspace, term"
          "$mainMod, g, togglegroup"
          "$mainMod, TAB, changegroupactive, f"
          "$mainMod SHIFT, TAB, changegroupactive, b"
          "$mainMod, z, focuswindow, title:kitty-journal"
          "$mainMod, period, exec, zsh -c 'wl-paste >> $JOURNALS/$(date +%Y-%m-%d).md && notify-send \"pasted into $(date +%Y-%m-%d).md!\"'"
          "$mainMod, v, exec, cliphist list | wofi --dmenu | cliphist decode | wl-copy"

          "$mainMod, h, movefocus, l"
          "$mainMod, l, movefocus, r"
          "$mainMod, k, movefocus, u"
          "$mainMod, j, movefocus, d"

          "$mainMod CTRL, h, swapwindow, l"
          "$mainMod CTRL, l, swapwindow, r"
          "$mainMod CTRL, k, swapwindow, u"
          "$mainMod CTRL, j, swapwindow, d"
          "$mainMod ALT, h, moveintogroup, l"
          "$mainMod ALT, l, moveintogroup, r"
          "$mainMod ALT, k, moveintogroup, u"
          "$mainMod ALT, j, moveintogroup, d"

          "$mainMod, 1, workspace, 1"
          "$mainMod, 2, workspace, 2"
          "$mainMod, 3, workspace, 3"
          "$mainMod, 4, workspace, 4"
          "$mainMod, 5, workspace, 5"
          "$mainMod, 6, workspace, 6"
          "$mainMod, 7, workspace, 7"
          "$mainMod, 8, workspace, 8"
          "$mainMod, 9, workspace, 9"
          "$mainMod, 0, workspace, 10"

          "$mainMod ALT, 1, movetoworkspace, 1"
          "$mainMod ALT, 2, movetoworkspace, 2"
          "$mainMod ALT, 3, movetoworkspace, 3"
          "$mainMod ALT, 4, movetoworkspace, 4"
          "$mainMod ALT, 5, movetoworkspace, 5"
          "$mainMod ALT, 6, movetoworkspace, 6"
          "$mainMod ALT, 7, movetoworkspace, 7"
          "$mainMod ALT, 8, movetoworkspace, 8"
          "$mainMod ALT, 9, movetoworkspace, 9"
          "$mainMod ALT, 0, movetoworkspace, 10"

          ", XF86AudioLowerVolume, exec, pactl -- set-sink-volume 0 -10%"
          ", XF86AudioRaiseVolume, exec, pactl -- set-sink-volume 0 +10%"
          ", XF86AudioMute, exec, pactl -- set-sink-mute 0 toggle"
          ", XF86AudioPrev, exec, playerctl previous"
          ", XF86AudioNext, exec, playerctl next"
          ", XF86AudioPlay, exec, playerctl play-pause"
          ", XF86Calculator, exec, galculator"

          ", XF86MonBrightnessDown, exec, ${pkgs.brightnessctl}/bin/brightnessctl set 10-"
          ", XF86MonBrightnessUp, exec, ${pkgs.brightnessctl}/bin/brightnessctl set +10"

          "$mainMod, bracketleft, focusmonitor, l"
          "$mainMod, bracketright, focusmonitor, r"
          "$mainMod ALT, bracketleft, movewindow, mon:-1"
          "$mainMod ALT, bracketright, movewindow, mon:+1"

          "$mainMod ALT CTRL, equal, exec, dunstctl set-paused toggle"
          "$mainMod ALT CTRL, bracketright, exec, systemctl reboot"

          "CTRL, Print, exec, grimblast copy area"
          "CTRL SHIFT, Print, exec, grimblast save area"
          "ALT CTRL SHIFT, Print, exec, grimblast copy active"
          ", Print, exec, grimblast copy output"
        ];

        bindm = [
          "$mainMod, mouse:272, movewindow"
          "$mainMod, mouse:273, resizewindow"
        ];

        bindl = [
          ", switch:on:Lid Switch, exec, hyprctl keyword monitor \"eDP-1, disable\""
          # TODO: Find a good way to reference monitor without hard codigin
          ", switch:off:Lid Switch, exec, hyprctl keyword monitor \"eDP-1, 2880x1920@60, 0x0, 1.66667\""
        ];
      };
    };
  };
}
