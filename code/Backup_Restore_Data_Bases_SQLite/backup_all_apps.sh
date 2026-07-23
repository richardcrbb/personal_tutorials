#!/bin/bash

BASE="$HOME/Backup_Restore_Data_Bases_SQLite"
APPS=("bitacora_financiera" "terminal_salto_libre" "working_hours") # Directories inside $BASE

for app in "${APPS[@]}"; do
	echo " >_ Running backup script of $app"
	if bash "$BASE/$app/backup.sh"; then
		echo "✅ $app backup script completed"
	else echo "🚫 $app backup script failed."
	fi
done

echo "Finished."
