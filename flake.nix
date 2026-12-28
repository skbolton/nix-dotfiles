{
  description = "Stephen Bolton's Dotfiles";

  nixConfig = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];
    substituters = [
      "https://cache.nixos.org"
    ];
    extraSubstituters = [
      "https://nix-community.cachix.org"
      "https://gufo.cachix.org"
    ];

    extra-trusted-public-keys = [
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
      "gufo.cachix.org-1:rfZe3n4lHINgyoACKzs5EthIZmBNvEyCCtufUpth0PE="
    ];
  };

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

    unstable.url = "github:NixOS/nixpkgs/nixos-unstable";

    nixos-generators = {
      url = "github:nix-community/nixos-generators";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    darwin = {
      url = "github:LnL7/nix-darwin/nix-darwin-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-homebrew.url = "github:zhaofengli/nix-homebrew";

    NixOS-WSL = {
      url = "github:nix-community/NixOS-WSL";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixos-hardware = {
      url = "github:NixOS/nixos-hardware/master";
    };

    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    snowfall-lib = {
      url = "github:snowfallorg/lib";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    stylix = {
      url = "github:nix-community/stylix/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    dms = {
      url = "github:AvengeMedia/DankMaterialShell/stable";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    mangowm = {
      url = "github:mangowm/mango";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    msnap = {
      url = "github:xtheeq/msnap";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    embark-bat-theme = {
      url = "github:embark-theme/bat";
      flake = false;
    };

    embark-vim = {
      url = "github:embark-theme/vim";
      flake = false;
    };

    dev-null-theme = {
      url = "github:skbolton/dev-null.nvim";
      flake = false;
    };

    evergloom-nvim = {
      url = "github:skbolton/evergloom.nvim";
      flake = false;
    };

    spelunk-nvim = {
      url = "github:EvWilson/spelunk.nvim";
      flake = false;
    };

    gossip-nvim.url = "github:skbolton/gossip.nvim";

    neorg-overlay.url = "github:nvim-neorg/nixpkgs-neorg-overlay";

    lz-n = {
      url = "github:nvim-neorocks/lz.n";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    gufo.url = "github:gufo-org/gufo";

    git-worktree-runner = {
      url = "github:coderabbitai/git-worktree-runner";
      flake = false;
    };

    zsh-almostontop = {
      url = "github:Valiev/almostontop";
      flake = false;
    };

    telescope-egrepify-nvim = {
      url = "github:fdschmidt93/telescope-egrepify.nvim";
      flake = false;
    };

    expert-lsp.url = "github:elixir-lang/expert";

    handy = {
      url = "github:cjpais/Handy";
      inputs.nixpkgs.follows = "nixpkgs";
      # bun2nix still evaluates x86_64-darwin, which nixpkgs 26.11 no longer supports.
      inputs.bun2nix.inputs.nixpkgs.url = "github:NixOS/nixpkgs/46db2e09e1d3f113a13c0d7b81e2f221c63b8ce9";
    };

    hermes-agent.url = "github:NousResearch/hermes-agent";

    slam.url = "github:skbolton/slam";

    graft.url = "github:skbolton/graft";
  };

  outputs =
    inputs:
    inputs.snowfall-lib.mkFlake {
      inherit inputs;

      src = ./.;

      snowfall.namespace = "delta";

      channels-config = {
        allowUnfree = true;
        permittedInsecurePackages = [
          "electron-32.3.3"
        ];
      };

      overlays = with inputs; [
        msnap.overlays.default
        neorg-overlay.overlays.default
      ];

      homes.modules = with inputs; [
        sops-nix.homeManagerModules.sops
        inputs.dms.homeModules.dank-material-shell
        inputs.mangowm.hmModules.mango
        handy.homeManagerModules.default
      ];

      systems.modules.nixos = with inputs; [
        stylix.nixosModules.stylix
        sops-nix.nixosModules.sops
        disko.nixosModules.disko
        hermes-agent.nixosModules.default
        dms.nixosModules.dank-material-shell
        inputs.mangowm.nixosModules.mango
      ];

      systems.hosts.weasel.modules = with inputs; [
        NixOS-WSL.nixosModules.wsl
      ];

      systems.modules.darwin = with inputs; [
        stylix.darwinModules.stylix
        nix-homebrew.darwinModules.nix-homebrew
      ];

      outputs-builder = channels: {
        formatter = channels.nixpkgs.nixfmt;
      };
    };
}
