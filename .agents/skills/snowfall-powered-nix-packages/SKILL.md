---
name: snowfall-powered-nix-packages
description: Use when adding, editing, or bumping a package under packages/, wrapping an upstream tool, or turning a script into a package. Covers sourcing upstream from a flake input instead of pinning hashes inline, the package shapes used here, and exposing the result as pkgs.delta.<name>.
---

Every directory under `packages/` containing a `default.nix` becomes `packages.<system>.<name>` and, through Snowfall's
automatic overlay, `pkgs.delta.<name>` in every module, host, and home. Use `pkgs.delta.<name>` at the use site.

Check `pkgs.<name>` and `pkgs.unstable.<name>` first; if upstream is already packaged, use it. If upstream is only an
overlay, add it to `overlays` in `flake.nix` instead of writing a package.

## Source upstream from a flake input

Upstream sources belong in `flake.nix` as inputs, not as a `fetchFromGitHub` with a version and hash inside the package.
An input keeps bumps to `nix flake update <input>` and leaves the package free of hand-maintained hashes:

```nix
# flake.nix inputs
git-worktree-runner = {
  url = "github:coderabbitai/git-worktree-runner";
  flake = false;
};
```

```nix
# packages/gtr/default.nix
{ stdenv, inputs, ... }:

stdenv.mkDerivation {
  name = "gtr";
  src = inputs.git-worktree-runner;
  ...
}
```

- `flake = false` for repos with no `flake.nix`.
- Add the input, then update the lock for just that input: `nix flake update <input>`. The same command bumps an
  input-backed package later.
- If upstream is a flake that already exports the package, skip `packages/` and use
  `inputs.<input>.packages.${system}.<name>` at the use site.
- Do not add `version`, `rev`, or `sha256`/`npmDepsHash` to track upstream. `packages/cosma` pins a
  `fetchFromGitHub` inline; treat it as an exception, not the pattern.

## What a package file can be

Any function that returns a derivation is valid. Snowfall only adds the arguments below and the `pkgs.delta`
namespacing, so use whichever nixpkgs builder fits (`stdenv.mkDerivation`, `writeShellApplication`,
`writeShellScriptBin`, `buildNpmPackage`, `pkgs.iosevka.override`, ...). Supporting files such as scripts or asset
directories sit beside `default.nix` and are referenced by relative path (`./name.sh`, `./fonts`); they are not
discovered as packages.

## Keep scripts Nix-free

Write scripts as standalone files beside `default.nix` and keep their contents free of Nix, store paths, and
repo-specific assumptions: `packages/fff/fff.sh` is plain bash, while `packages/fff/default.nix` is just a
`writeShellApplication` with `runtimeInputs` and `text = builtins.readFile ./fff.sh`. Let the wrapper builder inject
dependencies and environment at build time instead of interpolating them into the script. That way an artifact can be
handed to someone outside this repo as-is rather than requiring the Nix parts to be stripped out first.

## Arguments available to a package

Snowfall runs package files through `callPackage` over `pkgs` plus its own arguments, so any nixpkgs attribute can be
named as an argument and only the ones you list are passed:

```nix
{
  # Snowfall-injected; example values are for namespace "delta" on x86_64-linux
  lib,       # nixpkgs lib merged with every input's lib and this repo's lib/
  pkgs,      # overlays and this repo's packages (pkgs.delta.*) applied
  inputs,    # flake inputs, including self
  namespace, # "delta"
  system,    # architecture, e.g. "x86_64-linux"

  # Any attribute from nixpkgs
  stdenv,
  ...
}:
```
