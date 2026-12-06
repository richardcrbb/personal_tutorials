#!/bin/bash

set -o pipefail


# --------------------------------------------------
#imports
# --------------------------------------------------
core_backup_function="https://raw.githubusercontent.com/richardcrbb/personal_tutorials/refs/heads/main/code/Backup_Restore_Data_Bases_SQLite/bkp_one_app.sh"
core_restore_function="https://github.com/richardcrbb/personal_tutorials/raw/refs/heads/main/code/Backup_Restore_Data_Bases_SQLite/rst_one_app.sh"
APPJSON=$(curl -fsSL "https://github.com/richardcrbb/personal_tutorials/raw/refs/heads/main/code/Backup_Restore_Data_Bases_SQLite/conf.json")

# --------------------------------------------------
# assign
# --------------------------------------------------
#list of alias to variable apps
mapfile -t apps < <(jq -r '.apps | keys[]' <<< "$APPJSON")
#assign other variables
SERIAL=$(jq -r '.device.SERIAL' <<< "$APPJSON")
HOSTNAME=$(jq -r '.server.HOSTNAME' <<< "$APPJSON")
BACKUP_DIR=$(jq -r '.server.BACKUP_DIR' <<< "$APPJSON") #Backup parent dir






# --------------------------------------------------
# Function to backup
# --------------------------------------------------
BACKED_UP=0
SKIPPED=0
BACKUP() {
    local ALIAS="$1"
    APP_PACKAGE=$(jq -r  --arg JQALIAS "$ALIAS" '.apps[$JQALIAS].APP_PACKAGE' <<< "$APPJSON")
    #need to create the exact reference location of the backup
    BACKUP_DIR_DATETIME="$BACKUP_DIR/${APP_PACKAGE}/$(date +'%Y-%m-%d_%H%M%S')"
    mapfile -t DB_NAMES < <(jq -r --arg JQALIAS "$ALIAS" '.apps[$JQALIAS].DB_NAMES[]' <<< "$APPJSON")
    if bash <(curl -fsSL "$core_backup_function") "$SERIAL" "$HOSTNAME" "$BACKUP_DIR_DATETIME" "$APP_PACKAGE" "${DB_NAMES[@]}";then
        ((BACKED_UP+=1))
    else
        ((SKIPPED+=1))
    fi
    echo "--------------------------------------------------"
    if [[ $BACKED_UP == ${#apps[@]} ]]; then
        echo "✅ Backed up: $BACKED_UP out of ${#apps[@]} app(s)"
    else
        echo "Backed up: $BACKED_UP out of ${#apps[@]} app(s)"
    fi
    echo "--------------------------------------------------"
    if [[ $SKIPPED == 0 ]];then
        echo "Skipped: $SKIPPED app(s)"
    else
        echo "⚠️ Skipped: $SKIPPED app(s)"
    fi
    echo "--------------------------------------------------"
}




# --------------------------------------------------
# Function to restore
# --------------------------------------------------
RESTORE() {
    local ALIAS="$1"
    APP_PACKAGE=$(jq -r  --arg JQALIAS "$ALIAS" '.apps[$JQALIAS].APP_PACKAGE' <<< "$APPJSON")
    #need to create the parent dir of the backup
    BACKUP_DIR_PKG="$BACKUP_DIR/$APP_PACKAGE"
    mapfile -t DB_NAMES < <(jq -r --arg JQALIAS "$ALIAS" '.apps[$JQALIAS].DB_NAMES[]' <<< "$APPJSON")
    bash <(curl -fsSL "$core_restore_function") "$SERIAL" "$HOSTNAME" "$BACKUP_DIR_PKG" "$APP_PACKAGE" "${DB_NAMES[@]}"
    if [[ $? == 0 ]];then
        echo "✅ Restoration successful."
    else
        echo "❌ Restoration unsuccessful."
    fi
}







# --------------------------------------------------
# print options, gets input and executes either |backup| or |restore|
# --------------------------------------------------
echo
echo "Apps configured in the json file:"
echo
echo "0 - All"
for i in ${!apps[@]}; do
    echo "$((i+1)) - ${apps[i]}"
done
while true; do
    echo
    read -p "What would you like to do? [backup / restore / c to cancel] [backup]: " BACKUP_OR_RESTORE
    echo
    BACKUP_OR_RESTORE=${BACKUP_OR_RESTORE:-"backup"}
    echo "$BACKUP_OR_RESTORE"
    echo

    #check if the user wants to exit
    if [[ $BACKUP_OR_RESTORE == "c" ]]; then
        break
    fi

    if [[ $BACKUP_OR_RESTORE != "backup" && $BACKUP_OR_RESTORE != "restore" ]];then
        echo "❌Option not valid, Let's try again..."
        echo
        continue
    fi
    
    if [[ $BACKUP_OR_RESTORE == "restore" ]];then
        read -p "Which App would you like to restore? [ 1 - ${#apps[@]} / c to cancel] [1]: " input2
        echo
        input2=${input2:-1}
        echo "$apps[$((input2 - 1))]"
        echo

        
        #check if the user wants to exit
        if [[ $input2 == "c" ]]; then
            break
        fi

        #check if user wants to restore all of the databases.
        if [[ $input2 == 0 ]];then
            echo "❌This options is not available. You should not try to restore all the databases at once, try one by one, let's try again... "
            echo
            continue
        fi

        #check if it is digit or character and if it exists in the conf.json.
        if [[ "$input2" =~ ^[0-9]+$ && -v "apps[$((input2 - 1))]" ]];then
            read -p "Are you sure you want to restore ${apps[$(( input2 - 1 ))]}? [${apps[$(( input2 - 1 ))]} if yes / c to cancel]: " assurance2
            echo

            #check if the user wants to exit
            if [[ $assurance2 == "c" ]]; then
                break
            fi
            if [[ $assurance2 == ${apps[$(( input2 - 1 ))]} ]];then
                RESTORE "${apps[$(( input2 - 1 ))]}"
                #exit, do not execute the backup lines down in this script.... just the restore.
                echo
                exit
            else
                echo "❌Option not valid, Let's try again..."
                echo
                continue
            fi

        else
            echo "❌Option not valid, Let's try again..."
            echo
            continue
        fi
    fi


    read -p "Which App would you like to backup? [ 0 - ${#apps[@]} / c to cancel] [0]: " input
    echo
    input=${input:-0}
    echo "${apps[$((input - 1))]}"
    echo



    #check if the user wants to exit
    if [[ $input == "c" ]]; then
        break
    fi
    
    #check if user wants to backup all of them
    if [[ $input == 0 ]]; then
        read -p "Are you sure you want to backup all the databases? [yes/no]: " reassurance
        echo
        if [[ $reassurance == "yes" ]]; then
            for ALIAS in ${apps[@]}; do
                BACKUP "$ALIAS"
                echo
            done
            #after all iterations break the while loop
            break
        else
            echo "Let's try again..."
            echo
            continue
        fi
    fi



    #check if it is digit or character and if it exists in the conf.json.
    if [[ "$input" =~ ^[0-9]+$ && -v "apps[$((input - 1))]" ]]; then
        read -p "Are you sure you want to backup ${apps[$(( input - 1 ))]}? [yes/no]: " assurance
        echo
        
        #check if the user wants to update that specific db
        if [[ $assurance == "yes" ]]; then
            BACKUP "${apps[$((input - 1))]}"
            echo
            break
        else
            echo "Let's try again..."
            echo
            continue
        fi
    fi
    echo "Enter a valid option again or check if the database is set in apps.json file."
    echo
done
