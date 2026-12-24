#!/bin/bash

# Get the current mode (1 for performance, 2 for adaptive)
# The command is parsed to get just the number at the end.
CURRENT_MODE=$(nvidia-settings -q [gpu:0]/GpuPowerMizerMode | grep 'Attribute.* is' | awk -F ' ' '{print $6}' | sed 's/\.//')

if [ "$CURRENT_MODE" -eq 1 ]; then
    # If current mode is Performance (1), switch to Auto (2)
    nvidia-settings -a [gpu:0]/GpuPowerMizerMode=2
    notify-send "NVIDIA Power Profile" "Set to: Auto (Power Saving)" -i video-card
else
    # If current mode is not Performance (1), switch to Performance (1)
    nvidia-settings -a [gpu:0]/GpuPowerMizerMode=1
    notify-send "NVIDIA Power Profile" "Set to: Maximum Performance" -i video-card-pci
fi
