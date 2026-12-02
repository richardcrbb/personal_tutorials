#!/bin/bash

APP_PACKAGE="com.example.bitacora_financiera"
DB_NAMES=("papa_local_database.db" "bitacora_financiera.db")  # your data bases

core_function="https://raw.githubusercontent.com/richardcrbb/personal_tutorials/refs/heads/main/code/Backup_Restore_Data_Bases_SQLite/bkp_one_app.sh"

bash <(curl -fsSL "$core_function") "$APP_PACKAGE" "${DB_NAMES[@]}"