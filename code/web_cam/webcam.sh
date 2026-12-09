#!/bin/bash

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

scrcpy \
  -s "adb-87d99d3f-wOf7nd._adb-tls-connect._tcp" \
  --video-source=camera \
  --camera-id=1 \
  --camera-size=1920x1080 \
  --camera-fps=30 \
  --v4l2-sink=/dev/video10 \
  --no-window \
  --no-audio \
  "$@" \
  2>&1 | tee /tmp/scrcpy-webcam.log
