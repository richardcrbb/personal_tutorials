#!/bin/bash

#Check arguments
if [[ $# -lt 5 ]]; then
    echo "Usage: $0 SERIAL HOSTNAME BACKUP_DIR_PKG APP_PACKAGE DB_NAME [DB_NAME...]"
    exit 1
fi

# --------------------------------------------------
#Arguments
# --------------------------------------------------
SERIAL=$1 # serial of your device connected through adb
HOSTNAME=$2
BACKUP_DIR_PKG=$3
APP_PACKAGE=$4
shift 4 #deletes 4 previous arguments, so anything left is an acutal db
DB_NAMES=("$@")

# Get latest backup dir
LATEST_BACKUP=$(ssh $HOSTNAME "ls -td '${BACKUP_DIR_PKG}'/*/ | sort -r | head -n 1")  # Get the most recent backup	





set -Eeuo pipefail

# --------------------------------------------------
# Step 1: Verify SSH connection
# --------------------------------------------------

if ! ssh "$HOSTNAME" "true"; then
    echo "❌ Cannot connect to backup server."
    exit 1
fi

# --------------------------------------------------
# Step 2: Verify if there are backups
# --------------------------------------------------
if [ -z "$LATEST_BACKUP" ]; then
    echo "❌ No backup was found in the server directory: $BACKUP_DIR_PKG"
    exit 1
fi

# --------------------------------------------------
# Step 3: Verify ADB device
# --------------------------------------------------

if ! adb -s "$SERIAL" get-state >/dev/null 2>&1; then
    echo "❌ Android device is not available."
    exit 1
fi


# --------------------------------------------------
# Step 4: Restore each datebase
# --------------------------------------------------
RESTORED=0
SKIPPED=0
for DB_NAME in "${DB_NAMES[@]}"; do
    REMOTE_FILE="$LATEST_BACKUP/$DB_NAME"
    LOCAL_TMP="/data/local/tmp/$DB_NAME"
    
    if ! ssh "$HOSTNAME" "test -f '$REMOTE_FILE'"; then
        echo "⚠️ Warining: No $DB_NAME  database was found in the backup."
        ((SKIPPED+=1))
        continue
    fi
    echo "🔁 Restoring $DB_NAME..."

    # Step 1: Copy to /data/local/tmp temporarily
    if ! ssh $HOSTNAME "cat '$REMOTE_FILE'" | adb -s "$SERIAL" shell "cat > $LOCAL_TMP"; then
        echo "❌ Transfer failed: $DB_NAME"
        exit 1
    fi

    # Step 2: Move to the apps private directory
    adb -s "$SERIAL" shell "run-as $APP_PACKAGE cp $LOCAL_TMP databases/$DB_NAME"
    ((RESTORED+=1))

    # Step 3: Delete temporal file
    adb -s "$SERIAL" shell rm "/data/local/tmp/$DB_NAME"

    echo "📂 Restored from: $LATEST_BACKUP"
    echo "✅ $DB_NAME restored correctly!"
done

# --------------------------------------------------
# Step 7: Summary
# --------------------------------------------------

echo
echo "================================"
echo "✨ Restore process completed!"
echo "================================"
echo "✅ Restored: $RESTORED"
echo "⚠️ Skipped:  $SKIPPED"

echo
echo "🚀 Restart the application to see the changes."