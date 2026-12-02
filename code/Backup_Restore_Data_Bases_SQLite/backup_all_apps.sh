#!/bin/bash

set -o pipefail

base="https://raw.githubusercontent.com/richardcrbb/personal_tutorials/refs/heads/main/code/Backup_Restore_Data_Bases_SQLite"
bitacora="$base/backup_bitacora_financiera.sh"
terminal="$base/backup_terminal_salto_libre.sh"
working="$base/backup_working_hours.sh"

apps=("$bitacora" "$terminal" "$working")

for app in "${apps[@]}"; do
	echo "======================================"
    echo "Backing up: ${app##*/}"
    echo "======================================"
	if ! curl -fsSL "$app" | bash; then
        echo "❌ ERROR in ${app##*/}"
        exit 1
    fi

    echo "Finish: ${app##*/}"
done
echo "✅ All databases backed up successfully."