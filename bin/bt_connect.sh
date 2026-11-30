#!/bin/bash

# Usage: bt_connect.sh [MAC_ADDRESS]
# If no MAC provided, reads from ~/.config/bt_device_mac or prompts
# To set permanently: echo "XX:XX:XX:XX:XX:XX" > ~/.config/bt_device_mac

DEVICE="${1:-}"
if [ -z "$DEVICE" ] && [ -f "$HOME/.config/bt_device_mac" ]; then
    DEVICE=$(cat "$HOME/.config/bt_device_mac" | tr -d '[:space:]')
fi

if [ -z "$DEVICE" ]; then
    echo "No Bluetooth device MAC specified."
    echo "Usage: $0 <MAC_ADDRESS>"
    echo "Or create ~/.config/bt_device_mac with your device MAC."
    exit 1
fi

bluetoothctl power on
bluetoothctl connect "$DEVICE"