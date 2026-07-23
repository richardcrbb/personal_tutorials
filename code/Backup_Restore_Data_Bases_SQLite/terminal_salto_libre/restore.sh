#!/bin/bash

# Configuration
APP_PACKAGE="com.example.terminal_salto_libre"
DB_NAMES=("jump_logs.db")  # Just one database
BACKUP_DIR="$HOME/Documents/Backups_of_apps_databases/terminal_salto_libre_backup/$(date +'%Y-%m-%d_%H%M%S')"
SERIAL="adb-87d99d3f-wOf7nd._adb-tls-connect._tcp"


# Verify if there is backups
if [ -z "$LATEST_BACKUP" ]; then
    echo "❌ No backup was found in: $BACKUP_PARENT_DIR"
    exit 1
fi

echo "📂 Restored from: $LATEST_BACKUP"

# Restore each datebase
for DB_NAME in "${DB_NAMES[@]}"; do
    if [ -f "$LATEST_BACKUP/$DB_NAME" ]; then
        echo "🔁 Restoring $DB_NAME..."
        
        # Step 1: Copy to /data/local/tmp temporarily
        adb -s "$SERIAL" push "$LATEST_BACKUP/$DB_NAME" /data/local/tmp/
        
        # Step 2: Move to the apps private directory
        adb -s "$SERIAL" shell "run-as $APP_PACKAGE cp /data/local/tmp/$DB_NAME databases/$DB_NAME"
        
        # Step 3: Delete temporal file
        adb -s "$SERIAL" shell rm "/data/local/tmp/$DB_NAME"
        
        echo "✅ $DB_NAME restored correctly!"
    else
        echo "⚠️ Warining: No $DB_NAME  database was found in the backup."
    fi
done

echo "✨ Restore complete. Restart the app to see the changes."

sleep 10

