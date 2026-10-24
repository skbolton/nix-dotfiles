---
name: run-or-install-missing-software
description: Use when a command, tool, or package is missing, not installed, or unavailable in the current machine's environment. This includes running one-off tools to verify things as well as new dependencies that need to get added to a project to support development.
---

All of my machines are running Nix along with flake usage per project. If a command you want is not installed - reach
for Nix!

## Run a tool for one command

- One-shot: `nix run nixpkgs#<pkg> -- <args>`
- Ephemeral shell: `nix shell nixpkgs#<pkg> -c <cmd>`
- Multiple tools: `nix shell nixpkgs#a nixpkgs#b -c <cmd>`
- In a flake directory with a devshell: prefer `nix develop -c <cmd>`

## Make the dependency part of the environment

Use `nix run` and `nix shell` only when the tool is needed once. If the work depends on the tool repeating (builds,
tests, scripts, linting), add it to the environment instead so later runs do not need the wrapper:

- In a project with a flake: add the package to its `devShells` or package inputs, then use `nix develop -c <cmd>`.

## Rules

- Never suggest `nix-env -i`, `nix profile install`, or other imperative installs.
- Do not give up or ask the user to install something when Nix can provide it for the current command.

