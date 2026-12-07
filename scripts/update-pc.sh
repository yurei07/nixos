#!/usr/bin/env bash
set -euo pipefail

host=${NIHIL_PC:-192.168.0.150}
user=${NIHIL_PC_USER:-Prizrak}

ssh -t "$user@$host" '
	set -e
	cd /etc/nixos
	git pull --ff-only
	sudo nihil rebuild
	echo "PC updated."
'
