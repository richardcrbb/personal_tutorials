#!/bin/bash

#Check arguments
if [[ $# -lt 5 ]]; then
    echo "Usage: $0 SERIAL HOSTNAME BACKUP_DIR_DATETIME APP_PACKAGE DB_NAME [DB_NAME...]"
    exit 1
fi

#Arguments
SERIAL=$1 # serial of your device connected through adb
HOSTNAME=$2
BACKUP_DIR_DATETIME=$3
APP_PACKAGE=$4
shift 4 #deletes 4 previous arguments, so anything left is an acutal db
DB_NAMES=("$@")

#Configuration


#Temporary file cleanup
TEMP_DB=""
cleanup() {
    [[ -n "$TEMP_DB" ]] && rm -f "$TEMP_DB"
}
trap cleanup EXIT

#Create remote backup directory
if ! ssh "$HOSTNAME" "mkdir -p '$BACKUP_DIR_DATETIME'"; then
    echo "❌ Error in the ssh connection or creating remote directory."
    exit 1
fi

#Function if any error to rm dir
remove_remote_directory() {
    if ! ssh "$HOSTNAME" "rm -rf -- '$BACKUP_DIR_DATETIME'"; then
        echo "⚠️ Warning: could not remove remote backup directory: $BACKUP_DIR_DATETIME"
        return 1
    fi
}

#Backup each database of this app
if adb_error=$(adb -s "$SERIAL" get-state 2>&1 > /dev/null); then #this checks the connection with phone and catches error.
    for DB_NAME in "${DB_NAMES[@]}"; do
        echo "🔍 Creating backup of $DB_NAME..."
        
        #Extract DB
        TEMP_DB=$(mktemp)
        if ! adb -s "$SERIAL" exec-out run-as "$APP_PACKAGE" cat "databases/$DB_NAME" > "$TEMP_DB"; then
            echo "❌ Error extracting $DB_NAME from Android."
            remove_remote_directory
            exit 1
        fi

        #Check extracted file
        if [[ ! -s "$TEMP_DB" ]]; then
            echo "❌ Error: extracted database is empty."
            remove_remote_directory
            exit 1
        fi

        #Integrity check
        if integrity=$(sqlite3 $TEMP_DB "PRAGMA integrity_check;" 2>&1) && [[ "$integrity" == "ok" ]]; then
            echo "✅ Integrity check of $DB_NAME successful!"
        else
            echo "❌ Integrity check failed for $DB_NAME:"
            echo "$integrity"
            remove_remote_directory
            exit 1
        fi

        #Transfer DB
        if ! scp -q "$TEMP_DB" "$HOSTNAME":"$BACKUP_DIR_DATETIME/$DB_NAME"; then
            echo "❌ Error sending $DB_NAME to the server."
            remove_remote_directory
            exit 1
        fi
        
        #Success
        echo "✅ Backup of $DB_NAME successful!"


        #Remove temporary file
        rm -f "$TEMP_DB"
        TEMP_DB=""

    done
    echo "✨ Process completed. Backups saved in server's directory: $BACKUP_DIR_DATETIME"
else
    echo "❌ Error: $adb_error"
    remove_remote_directory
    exit 1
fi


