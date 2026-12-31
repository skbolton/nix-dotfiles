# Agent Instructions

This flake manages the NixOS, nix-darwin, Home Manager, installer, and package configurations for all machines in this
repository. It uses [Snowfall Lib](https://snowfall.org/guides/lib/quickstart/) to discover files and generate flake
outputs from their paths.

## Repository Layout

Snowfall discovers components from directories containing a `default.nix`:

| Component | Discovery path | Output or behavior |
| --- | --- | --- |
| [Systems and images](https://snowfall.org/guides/lib/systems/) | `systems/<arch>/<name>/default.nix` | `nixosConfigurations.<name>`, `darwinConfigurations.<name>`, or `install-isoConfigurations.<name>` |
| [Homes](https://snowfall.org/guides/lib/homes/) | `homes/<arch>/<user>@<host>/default.nix` | `homeConfigurations."<user>@<host>"` |
| [Modules](https://snowfall.org/guides/lib/modules/) | `modules/{nixos,darwin,home}/**/default.nix` | Automatically imported into matching configurations |
| [Packages](https://snowfall.org/guides/lib/packages/) | `packages/<name>/default.nix` | `packages.<system>.<name>` and `pkgs.delta.<name>` |
| [Shells](https://snowfall.org/guides/lib/shells/) | `shells/<name>/default.nix` | `devShells.<system>.<name>` |
| [Overlays](https://snowfall.org/guides/lib/overlays/) | `overlays/<name>/default.nix` | Exported and applied to the flake's package sets |

Do not manually import shared modules; local supporting files may still be imported. The `unstable` overlay provides
`pkgs.unstable`. Reusable module options use `config.delta.*` and `options.delta.*`; each module declares its own
options. The default development shell (`nix develop`, or automatically via `.envrc` with direnv; `shells/default/`)
provides tools used to work on this flake, such as `sops`.

## Validation Workflow

After changing Nix code, run the applicable steps below from the repository root. If a check fails or cannot run, report
it and do not describe validation as passing. Never modify `flake.lock`; the commands below pass
`--no-update-lock-file`.

Validation is evaluation-first: evaluating a derivation path runs the module system (options, types, imports,
assertions, thrown errors) without building or downloading. Build only to catch build-time failures, and never build
another host's toplevel — evaluate it instead.

1. **Parse every changed Nix file.**

   ```bash
   nix-instantiate --parse path/to/changed-file.nix >/dev/null
   ```

2. **Check the flake.** Validates flake structure and output schemas for the current system only; this flake defines no
   checks, so it does not replace step 3.

   ```bash
   nix flake check --no-update-lock-file
   ```

3. **Evaluate every affected configuration.** One `nix eval` per category evaluates nixpkgs once. `--offline` prevents
   fetching sources; drop it only when a flake input is not yet in the store, and say that it was fetched. Evaluation is
   platform-independent.

   ```bash
   nix eval --offline --json --no-update-lock-file '.#nixosConfigurations' \
     --apply 'builtins.mapAttrs (_: c: c.config.system.build.toplevel.drvPath)' >/dev/null
   nix eval --offline --json --no-update-lock-file '.#darwinConfigurations' \
     --apply 'builtins.mapAttrs (_: c: c.system.drvPath)' >/dev/null
   nix eval --offline --raw --no-update-lock-file '.#install-isoConfigurations.<name>.drvPath' >/dev/null
   ```

   Evaluation does not catch build-time failures (wrong hash, patch that no longer applies, missing build input);
   step 4 covers those. Host configurations embed their homes; do not evaluate `.#homeConfigurations."<user>@<host>"`
   standalone, because stylix themes rely on NixOS auto-inheritance for the palette. A shared module affects every
   configuration of the matching type; when scope is uncertain, evaluate the whole category.

4. **Build only derivations whose build can fail without evaluation catching it.** Prefer the smallest affected output:

   ```bash
   nix build --no-link --no-update-lock-file '.#packages.<system>.<name>'
   nix build --no-link --no-update-lock-file '.#devShells.<system>.default'
   ```

   Build a host toplevel only for the host you are running on (match `hostname` against `systems/`), when the change can
   fail at build time or the user asks. Do not build `.#homeConfigurations."<user>@<host>".activationPackage`.
   `--no-link` avoids a `result` symlink.

5. **Format every changed Nix file.**

   ```bash
   nix fmt --no-update-lock-file path/to/changed-file.nix [other-changed-file.nix...]
   ```

Git-backed flake references ignore untracked files. To validate a new file without staging it, use a `path:.` reference
(for example, `nix flake check --no-update-lock-file 'path:.'`) only after inspecting untracked files for secrets or
generated artifacts that must not enter the Nix store. Do not stage files solely for validation.

## Safety Boundary

Configuration activation is always user-triggered. Never switch, boot, test, or activate a system or home generation,
including `nixos-rebuild switch`, `nixos-rebuild boot`, `nixos-rebuild test`, `darwin-rebuild switch`,
`home-manager switch`, or an activation script. Do not use `sudo` for validation. `nix eval`, `nix flake check`, and
`nix build --no-link` are allowed because they do not apply the configuration.

Never place private keys or plaintext secrets in Nix source, including the installer image configuration. Do not
decrypt or modify secret material without explicit approval.
