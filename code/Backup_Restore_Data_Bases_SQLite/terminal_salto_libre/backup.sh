#!/bin/bash

# Configuration
APP_PACKAGE="com.example.terminal_salto_libre"
DB_NAMES=("jump_logs.db")  # Just one database
BACKUP_DIR="$HOME/Documents/Backups_of_apps_databases/terminal_salto_libre_backup/$(date +'%Y-%m-%d_%H%M%S')"
SERIAL="adb-87d99d3f-wOf7nd._adb-tls-connect._tcp"


# Create backup directory
mkdir -p "$BACKUP_DIR"

# backup each database of this app
for DB_NAME in "${DB_NAMES[@]}"; do
    echo "🔍 Creating backup of $DB_NAME..."
    adb -s "$SERIAL" exec-out run-as "$APP_PACKAGE" cat "databases/$DB_NAME" > "$BACKUP_DIR/$DB_NAME"
    
    # Integrity check
    if sqlite3 "$BACKUP_DIR/$DB_NAME" "PRAGMA integrity_check;" | grep -q "ok"; then
        echo "✅ Backup of $DB_NAME successful! Saved in: $BACKUP_DIR/$DB_NAME"
    	sleep 3
    else
        echo "❌ Error: backup of $DB_NAME is corrupt!"
        rm "$BACKUP_DIR/$DB_NAME"  # Delete corrupt backup
    sleep 5
    fi
    
	
done

echo "✨ Process completed. Backups saved in: $BACKUP_DIR"

