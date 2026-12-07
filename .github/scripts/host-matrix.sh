#!/usr/bin/env bash
set -euo pipefail

platforms=$(nix eval --json --no-update-lock-file .#nixosConfigurations \
  --apply 'builtins.mapAttrs (_: host: host.pkgs.stdenv.hostPlatform.system)')

jq -ce '
  {"x86_64-linux": "ubuntu-latest", "aarch64-linux": "ubuntu-24.04-arm"} as $runners
  | to_entries
  | if length == 0 then error("The flake exports no NixOS hosts") else . end
  | {include: map({
      host: .key,
      runner: ($runners[.value] // error("No runner for \(.key) on \(.value)"))
    })}
' <<< "$platforms"
