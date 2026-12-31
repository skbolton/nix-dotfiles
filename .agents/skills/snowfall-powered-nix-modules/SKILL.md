---
name: snowfall-powered-nix-modules
description: Use when creating, editing, or enabling a Snowfall module for NixOS, nix-darwin, or Home Manager, or when moving configuration into a module. Covers choosing the platform directory, writing the module, and enabling it per host or per home.
---

Snowfall auto-imports every `default.nix` under `modules/<platform>/` into the matching configurations. The directory
path becomes the module name, and nested directories are allowed (`modules/home/desktop/wayland/hyprland`). Other files
in a module directory are local helpers or data and are not discovered.

## Pick the platform directory

| Directory | Module system | Applies to |
| --- | --- | --- |
| `modules/nixos/` | NixOS | every NixOS host |
| `modules/darwin/` | nix-darwin | every macOS host |
| `modules/home/` | Home Manager | every user on every host, Linux and macOS |

Choose by what the options configure: system-wide settings and services (`services.*`, `environment.systemPackages`,
`networking.*`, `boot.*`, `users.*`) go in `modules/nixos` or `modules/darwin`; user-level configuration
(`home.packages`, `programs.*`, `xdg.*`, dotfiles) goes in `modules/home`.

When a feature needs both a system and a user part, add a module to each platform directory at the same relative path
and drive both from one option, `delta.<name>`.

## Write the module

```nix
{
  lib,
  config,
  pkgs,
  ...
}:

let
  cfg = config.delta.<name>;
in
{
  options.delta.<name> = {
    enable = lib.mkEnableOption "<name>";
  };

  config = lib.mkIf cfg.enable {
    # configuration
  };
}
```

- Declare options under `delta.*` inside the module; do not reuse another module's option name. `lib.mkEnableOption`
  takes the feature name (`"tailscale"`, `"ai"`), not a sentence.
- Use `pkgs.unstable.<pkg>` for unstable packages, `pkgs.delta.<name>` for this repo's packages, and
  `inputs.<input>.packages.${system}.<name>` for packages from flake inputs.
- A module with no `options`/`enable` applies unconditionally to every configuration of that platform
  (`modules/home/git` is an example). Prefer the opt-in `enable` pattern unless the feature is universal.
- Home modules run on both Linux and macOS homes. Guard platform differences with `pkgs.stdenv.hostPlatform.isLinux` or
  `isDarwin`.
- Reference helper files and data in the module directory by relative path (`./zk.toml`).

### Arguments available to a module

Snowfall passes its own arguments on top of the module system's. List only the ones you use, but the metadata is there
when a module needs to branch by target or host:

```nix
{
  # Snowfall-injected
  lib,       # nixpkgs lib merged with every input's lib and this repo's lib/
  pkgs,      # overlays and this repo's packages (pkgs.delta.*) applied
  inputs,    # flake inputs

  # Snowfall metadata; example values are for x86_64-linux host "neo"
  namespace, # "delta"
  system,    # architecture, e.g. "x86_64-linux"
  target,    # architecture and format, e.g. "x86_64-linux", "x86_64-install-iso"
  format,    # platform format: "linux", "darwin", "iso", ...
  host,      # name of the host this configuration is being built for
  systems,   # attrset of every defined host, keyed by name
  virtual,   # true for nixos-generators targets

  # Home modules only
  user,      # user name, e.g. "orlando"

  # From the module system
  config,
  options,
  modulesPath,
  ...
}:
```

## Enable it

- System module: set `delta.<name>.enable = true;` in the host's `systems/<arch>-<format>/<host>/default.nix`.
- Home module: set `delta.<name>.enable = true;` in the matching `homes/<arch>-<format>/<user>@<host>/default.nix`.
- A module from another flake is not discovered from `modules/`; add it to `flake.nix`: `systems.modules.nixos`,
  `systems.modules.darwin`, `homes.modules`, or to one host or user via `systems.hosts.<host>.modules` or
  `homes.users."<user>@<host>".modules`.
