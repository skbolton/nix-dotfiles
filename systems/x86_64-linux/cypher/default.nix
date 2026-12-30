# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).

{
  inputs,
  config,
  lib,
  pkgs,
  system,
  ...
}:

{
  imports = [
    ./disks.nix
    ./hardware.nix
  ];

  nixpkgs.config.allowUnfree = true;
  nix = {
    settings = {
      trusted-users = [
        "root"
        "@wheel"
      ];
    };
  };

  # Use the systemd-boot EFI boot loader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.systemd-boot.configurationLimit = 10;
  boot.loader.efi.canTouchEfiVariables = true;

  boot.kernelParams = [
    "amd_iommu=off"
    "ttm.pages_limit=33554432"
    "ttm.page_pool_size=33554432"
  ];

  networking.hostName = "cypher";
  networking.networkmanager.enable = true;
  networking.networkmanager.wifi.backend = "iwd";

  # Set your time zone.
  time.timeZone = "America/New_York";

  users.users.root.openssh = {
    authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIOsUvi/j/2Gs8QkZ5S0/bGsK/BhmU8n24eDFCc7GZx9 cardno:13_494_293"
    ];
  };

  environment.shells = [ pkgs.zsh ];
  programs.zsh.enable = true;

  sops.secrets.cypher-password = {
    neededForUsers = true;
  };

  users.users.nixos = {
    isNormalUser = true;
    hashedPasswordFile = config.sops.secrets.cypher-password.path;
    extraGroups = [
      "wheel"
      "docker"
    ];
    shell = pkgs.zsh;
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIOsUvi/j/2Gs8QkZ5S0/bGsK/BhmU8n24eDFCc7GZx9 cardno:13_494_293"
    ];
  };

  environment.systemPackages = with pkgs; [
    postgresql
    arion
    pciutils
    git
    vim
    neovim
    wget
    python3Packages.huggingface-hub
    inputs.gufo.packages.${system}.default
  ];

  services.openssh.enable = true;
  services.openssh.extraConfig = ''
    StreamLocalBindUnlink yes
  '';

  security.sudo.wheelNeedsPassword = false;

  delta.theme.enable = true;
  delta.theme.palette = "dev-null";
  delta.backup.enable = true;
  delta.backup.extraGroups = [
    "vaultwarden"
    "paperless"
  ];

  delta.forgejo = {
    enable = true;
    domain = "git.gorgon-procyon.ts.net";
    ssh_domain = "cypher.gorgon-procyon.ts.net";
  };

  delta.tailscale.enable = true;

  sops.secrets.affine-secrets = { };

  networking.firewall.allowedTCPPorts = [
    config.services.paperless.port
    config.services.searx.settings.server.port
    9001
    9002
  ];

  sops.secrets.cloudflared-tunnel-creds = { };

  services.cloudflared = {
    enable = true;

    tunnels."d169a480-91ac-4e26-b362-6a1d3a53ccbd" = {
      credentialsFile = "${config.sops.secrets.cloudflared-tunnel-creds.path}";
      ingress = {
        "zai.zionlab.online" = "http://localhost:${toString config.delta.llama-swap.port}";
        "zai-logs.zionlab.online" = "http://construct.home.arpa:11434";
        "chat.zionlab.online" = "http://localhost:${toString config.services.open-webui.port}";
        "search.zionlab.online" = "http://localhost:${toString config.services.searx.settings.server.port}";
        "noise.zionlab.online" = "http://localhost:9002";
      };

      default = "http_status:404";
    };
  };

  sops.secrets.paperless-gpt-secrets = { };

  virtualisation.oci-containers = {
    backend = "docker";

    containers = {
      kokoro = {
        image = "ghcr.io/remsky/kokoro-fastapi-gpu";
        ports = [ "9001:8880" ];
      };

      paperless-gpt = {
        image = "icereed/paperless-gpt:latest";
        environmentFiles = [ config.sops.secrets.paperless-gpt-secrets.path ];
        environment = {
          PAPERLESS_BASE_URL = "http://cypher.home.arpa:${toString config.services.paperless.port}";
          MANUAL_TAG = "gpt";
          AUTO_TAG = "gpt-auto";
          AUTO_OCR_TAG = "gpt-ocr-auto";

          LLM_PROVIDER = "openai";
          LLM_MODEL = "Qwen3.8-Flash-Next";
          OCR_PROVIDER = "llm";
          VISION_LLM_PROVIDER = "openai";
          VISION_LLM_MODEL = "Qwen3.8-Flash-Next";
          OPENAI_BASE_URL = "http://cypher.home.arpa:11434/v1";
          OPENAI_API_KEY = "notneeded";
          PDF_UPLOAD = "false";
          CREATE_NEW_TAGS = "true";
          PDF_OCR_COMPLETE_TAG = "paperless-gpt-ocr-complete";
          LOG_LEVEL = "info";
        };
      };

      moodist = {
        image = "ghcr.io/remvze/moodist:latest";
        ports = [ "9002:8080" ];
      };
    };
  };

  sops.secrets.caddy-secrets = { };

  services.caddy = {
    enable = true;
    environmentFile = config.sops.secrets.caddy-secrets.path;
    package = pkgs.caddy.withPlugins {
      plugins = [ "github.com/tailscale/caddy-tailscale@v0.0.0-20260826180304-de41b249af4f" ];
      hash = "sha256-rEHeikLdkqExyUj2yB/RNyU4nknsAaBWjtRDVQYqWjw=";
    };

    virtualHosts."https://${config.services.paperless.domain}" = {
      extraConfig = ''
        bind tailscale/paper
        tailscale_auth
        reverse_proxy ${config.services.paperless.address}:${toString config.services.paperless.port} {
          header_up X-Webauth-User {http.auth.user.tailscale_user}
        }
      '';
    };

    virtualHosts."https://${config.services.vaultwarden.domain}" = {
      extraConfig = ''
        bind tailscale/vault
        tailscale_auth
        reverse_proxy ${config.services.vaultwarden.config.ROCKET_ADDRESS}:${toString config.services.vaultwarden.config.ROCKET_PORT} {
          header_up X-Webauth-User {http.auth.user.tailscale_user}
        }
      '';
    };

    virtualHosts."https://task-sync.gorgon-procyon.ts.net" = {
      extraConfig = ''
        bind tailscale/task-sync
        tailscale_auth
        reverse_proxy ${config.services.taskchampion-sync-server.host}:${toString config.services.taskchampion-sync-server.port} {
          header_up X-Webauth-User {http.auth.user.tailscale_user}
        }
      '';
    };
  };

  sops.secrets.paperless-admin-password = { };
  sops.secrets.paperless-env-file = { };

  services.paperless = {
    enable = true;
    package = pkgs.unstable.paperless-ngx;
    dataDir = "/var/zion-data/paperless";
    domain = "paper.gorgon-procyon.ts.net";
    address = "0.0.0.0";
    passwordFile = config.sops.secrets.paperless-admin-password.path;
    environmentFile = config.sops.secrets.paperless-env-file.path;
    database.createLocally = true;
  };

  sops.secrets.vaultwarden-secrets = { };

  services.vaultwarden = {
    enable = true;
    domain = "vault.gorgon-procyon.ts.net";
    dbBackend = "sqlite";
    backupDir = "/var/zion-data/vaultwarden";
    config.ROCKET_ADDRESS = "127.0.0.1";
    config.ROCKET_PORT = 8222;
    environmentFile = config.sops.secrets.vaultwarden-secrets.path;
  };

  sops.secrets.searxng-secrets = { };

  services.searx = {
    enable = true;
    domain = "search.zionlab.online";
    settings = {
      server.port = 8333;
      server.bind_address = "0.0.0.0";
      server.secret_key = "$SEARXNG_SECRET_KEY";
      search.formats = [
        "html"
        "json"
      ];
    };
    environmentFile = config.sops.secrets.searxng-secrets.path;
  };

  services.gufo-model-sync = {
    enable = true;
    models = [
      "nemochonk-nano-95b-a7b-q4"
      "flash-next-q4"
    ];
    onCalendar = "weekly";
  };

  systemd.services.llama-swap = {
    environment = {
      GUFO_MODELS_DIR = config.services.gufo-model-sync.directory;
      HOME = "/var/lib/llama-swap";
    };
    serviceConfig = {
      StateDirectory = "llama-swap";
      LimitMEMLOCK = "infinity";
    };
  };

  delta.llama-swap = {
    enable = true;
    listenAddress = "0.0.0.0";
    port = 11434;
    openFirewall = true;
    supplementaryGroups = [ "gufo" ];
    settings =
      let
        mkGufoModel = model: servedModelName: {
          checkEndpoint = "/ready";
          cmd = inputs.gufo.lib.${system}.mkServe {
            inherit model servedModelName;
            port = "\${PORT}";
            extraArgs = [ "--no-download" ];
          };
        };
      in
      {
        logLevel = "debug";
        healthCheckTimeout = 300;
        includeAliasesInList = true;
        models."Qwen3.8-Flash-Next" = mkGufoModel "flash-next-q4" "Qwen3.8-Flash-Next";
        models.mistral-5-nano = mkGufoModel "nemochonk-nano-95b-a7b-q4" "mistral-5-nano";

        hooks.on_startup.preload = [ "mistral-5-nano" ];

        peers.zionlab = {
          proxy = "http://construct.home.arpa:11434";
          catalog.transitive = true;
        };
      };
  };

  services.open-webui.enable = true;
  services.open-webui.package = pkgs.unstable.open-webui;
  services.open-webui.openFirewall = true;
  services.open-webui.host = "0.0.0.0";
  services.open-webui.port = 8080;
  services.open-webui.environment = {
    WEBUI_AUTH_TRUSTED_EMAIL_HEADER = "Cf-Access-Authenticated-User-Email";
    ANONYMIZED_TELEMETRY = "False";
    DO_NOT_TRACK = "True";
    SCARF_NO_ANALYTICS = "True";
  };

  programs = {
    steam = {
      enable = true;
      gamescopeSession.enable = true;
    };

    gamescope = {
      enable = true;
      capSysNice = true;
    };
  };

  services = {
    getty.autologinUser = "nixos";
    greetd = {
      enable = true;
      settings = {
        default_session = {
          command = "${lib.getExe pkgs.gamescope} -f -e --xwayland-count 2 --hdr-enabled --hdr-itm-enabled -- steam -pipewire-dmabuf -gamepadui -tenfoot > /dev/null 2>&1";
          user = "nixos";
        };
      };
    };
  };

  services.taskchampion-sync-server = {
    enable = true;
  };

  # Open ports in the firewall.
  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.
  # networking.firewall.enable = false;

  # Copy the NixOS configuration file and link it from the resulting system
  # (/run/current-system/configuration.nix). This is useful in case you
  # accidentally delete configuration.nix.
  # system.copySystemConfiguration = true;

  # This option defines the first version of NixOS you have installed on this particular machine,
  # and is used to maintain compatibility with application data (e.g. databases) created on older NixOS versions.
  #
  # Most users should NEVER change this value after the initial install, for any reason,
  # even if you've upgraded your system to a new NixOS release.
  #
  # This value does NOT affect the Nixpkgs version your packages and OS are pulled from,
  # so changing it will NOT upgrade your system - see https://nixos.org/manual/nixos/stable/#sec-upgrading for how
  # to actually do that.
  #
  # This value being lower than the current NixOS release does NOT mean your system is
  # out of date, out of support, or vulnerable.
  #
  # Do NOT change this value unless you have manually inspected all the changes it would make to your configuration,
  # and migrated your data accordingly.
  #
  # For more information, see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
  system.stateVersion = "24.11"; # Did you read the comment?

}
