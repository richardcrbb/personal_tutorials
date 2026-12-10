#!/bin/bash

SCRCPY_PID=""

cleanup() {
    echo "Stopping scrcpy..."

    if [[ -n "$SCRCPY_PID" ]]; then
        kill "$SCRCPY_PID" 2>/dev/null
        wait "$SCRCPY_PID" 2>/dev/null
    fi

    echo "Webcam stopped."
    exit 130
}

trap cleanup INT TERM

# 1. Create [virtual webcam] dev, if it doesn't exist.
if [[ ! -e /dev/video10 ]]; then
    echo "Creating Xiaomi 14 virtual webcam..."

    sudo modprobe v4l2loopback \
        devices=1 \
        video_nr=10 \
        card_label="Xiaomi 14 Webcam" \
        exclusive_caps=1

    if [[ ! -e /dev/video10 ]]; then
        echo "Error: Could not create virtual webcam."
        exit 1
    fi
fi

# 2. Start scrcpy
echo "Starting Xiaomi 14 webcam..."

while true; do

    #Resets the log
    > /tmp/scrcpy-webcam.log
    #Starts the webcam in the background
    scrcpy \
    -s "adb-87d99d3f-wOf7nd._adb-tls-connect._tcp" \
    --video-source=camera \
    --camera-id=1 \
    --camera-size=3264x1836 \
    --camera-fps=30 \
    --capture-orientation=270 \
    --v4l2-sink=/dev/video10 \
    --no-window \
    --no-audio \
    "$@" \
    2>&1 | tee /tmp/scrcpy-webcam.log &

    #Gets the webcam PID
    SCRCPY_PID=$(pgrep -n -x scrcpy)

    #check every 0.2 secs that the log does not have any warning
    while true; do
        if grep -q "Camera capture failed:" /tmp/scrcpy-webcam.log; then
            echo "Camera failure detected!"
            kill "$SCRCPY_PID"
            break
        fi
        sleep 0.2
    done

    #waits until scrcpy is killed
    wait "$SCRCPY_PID"

    echo "Restarting scrcpy..."
    sleep 1

done