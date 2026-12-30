#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

hosts=(nixos iso)
for host in "${hosts[@]}"; do
	echo "==> eval ${host}"
	nix eval ".#nixosConfigurations.${host}.config.system.build.toplevel.drvPath"
done
