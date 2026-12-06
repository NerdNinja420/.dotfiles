#!/bin/bash

# Audio Diagnostics Script for Arch Linux with WirePlumber
# This script collects comprehensive audio system information
# to diagnose HDMI audio switching issues

OUTPUT_FILE="audio_diagnostics_$(date +%Y%m%d_%H%M%S).txt"

echo "==================================================" | tee $OUTPUT_FILE
echo "Audio System Diagnostics Report" | tee -a $OUTPUT_FILE
echo "Generated: $(date)" | tee -a $OUTPUT_FILE
echo "==================================================" | tee -a $OUTPUT_FILE
echo "" | tee -a $OUTPUT_FILE

# System Information
echo "=== SYSTEM INFORMATION ===" | tee -a $OUTPUT_FILE
echo "Kernel: $(uname -r)" | tee -a $OUTPUT_FILE
echo "Distribution: $(cat /etc/os-release | grep PRETTY_NAME | cut -d= -f2)" | tee -a $OUTPUT_FILE
echo "" | tee -a $OUTPUT_FILE

# Check audio services status
echo "=== AUDIO SERVICE STATUS ===" | tee -a $OUTPUT_FILE
echo "PipeWire Status:" | tee -a $OUTPUT_FILE
systemctl --user status pipewire.service --no-pager 2>&1 | tee -a $OUTPUT_FILE
echo "" | tee -a $OUTPUT_FILE
echo "WirePlumber Status:" | tee -a $OUTPUT_FILE
systemctl --user status wireplumber.service --no-pager 2>&1 | tee -a $OUTPUT_FILE
echo "" | tee -a $OUTPUT_FILE

# List all audio devices
echo "=== PACTL INFO ===" | tee -a $OUTPUT_FILE
pactl info 2>&1 | tee -a $OUTPUT_FILE
echo "" | tee -a $OUTPUT_FILE

# List all sinks (output devices)
echo "=== AUDIO SINKS (Output Devices) ===" | tee -a $OUTPUT_FILE
pactl list sinks 2>&1 | tee -a $OUTPUT_FILE
echo "" | tee -a $OUTPUT_FILE

# List all sources (input devices)
echo "=== AUDIO SOURCES (Input Devices) ===" | tee -a $OUTPUT_FILE
pactl list sources short 2>&1 | tee -a $OUTPUT_FILE
echo "" | tee -a $OUTPUT_FILE

# Current default sink
echo "=== DEFAULT SINK ===" | tee -a $OUTPUT_FILE
pactl get-default-sink 2>&1 | tee -a $OUTPUT_FILE
echo "" | tee -a $OUTPUT_FILE

# Current default source
echo "=== DEFAULT SOURCE ===" | tee -a $OUTPUT_FILE
pactl get-default-source 2>&1 | tee -a $OUTPUT_FILE
echo "" | tee -a $OUTPUT_FILE

# List all cards
echo "=== AUDIO CARDS ===" | tee -a $OUTPUT_FILE
pactl list cards 2>&1 | tee -a $OUTPUT_FILE
echo "" | tee -a $OUTPUT_FILE

# WirePlumber status
echo "=== WIREPLUMBER STATUS ===" | tee -a $OUTPUT_FILE
wpctl status 2>&1 | tee -a $OUTPUT_FILE
echo "" | tee -a $OUTPUT_FILE

# List all PipeWire objects
echo "=== PIPEWIRE OBJECTS ===" | tee -a $OUTPUT_FILE
pw-cli list-objects 2>&1 | head -100 | tee -a $OUTPUT_FILE
echo "... (truncated for brevity, showing first 100 lines)" | tee -a $OUTPUT_FILE
echo "" | tee -a $OUTPUT_FILE

# Monitor information
echo "=== CONNECTED MONITORS ===" | tee -a $OUTPUT_FILE
if command -v xrandr &> /dev/null; then
    xrandr --listmonitors 2>&1 | tee -a $OUTPUT_FILE
    echo "" | tee -a $OUTPUT_FILE
    echo "Detailed monitor info:" | tee -a $OUTPUT_FILE
    xrandr 2>&1 | tee -a $OUTPUT_FILE
else
    echo "xrandr not found. If using Wayland:" | tee -a $OUTPUT_FILE
    if command -v wlr-randr &> /dev/null; then
        wlr-randr 2>&1 | tee -a $OUTPUT_FILE
    else
        echo "wlr-randr not found" | tee -a $OUTPUT_FILE
    fi
fi
echo "" | tee -a $OUTPUT_FILE

# ALSA information
echo "=== ALSA CARDS ===" | tee -a $OUTPUT_FILE
cat /proc/asound/cards 2>&1 | tee -a $OUTPUT_FILE
echo "" | tee -a $OUTPUT_FILE

echo "=== ALSA DEVICES ===" | tee -a $OUTPUT_FILE
aplay -l 2>&1 | tee -a $OUTPUT_FILE
echo "" | tee -a $OUTPUT_FILE

# WirePlumber configuration
echo "=== WIREPLUMBER CONFIGURATION ===" | tee -a $OUTPUT_FILE
echo "Config directories checked:" | tee -a $OUTPUT_FILE
for dir in /etc/wireplumber ~/.config/wireplumber /usr/share/wireplumber; do
    if [ -d "$dir" ]; then
        echo "  $dir exists" | tee -a $OUTPUT_FILE
        echo "  Contents:" | tee -a $OUTPUT_FILE
        ls -la "$dir" 2>&1 | sed 's/^/    /' | tee -a $OUTPUT_FILE
    else
        echo "  $dir does not exist" | tee -a $OUTPUT_FILE
    fi
done
echo "" | tee -a $OUTPUT_FILE

# Check for custom WirePlumber rules
echo "=== CUSTOM WIREPLUMBER RULES ===" | tee -a $OUTPUT_FILE
for dir in /etc/wireplumber ~/.config/wireplumber; do
    if [ -d "$dir" ]; then
        echo "Checking $dir for .conf files:" | tee -a $OUTPUT_FILE
        find "$dir" -name "*.conf" -type f 2>/dev/null | while read -r file; do
            echo "  File: $file" | tee -a $OUTPUT_FILE
            echo "  --- Content Start ---" | tee -a $OUTPUT_FILE
            cat "$file" 2>&1 | sed 's/^/  /' | tee -a $OUTPUT_FILE
            echo "  --- Content End ---" | tee -a $OUTPUT_FILE
        done
    fi
done
echo "" | tee -a $OUTPUT_FILE

# PipeWire configuration
echo "=== PIPEWIRE CONFIGURATION ===" | tee -a $OUTPUT_FILE
for dir in /etc/pipewire ~/.config/pipewire /usr/share/pipewire; do
    if [ -d "$dir" ]; then
        echo "  $dir exists" | tee -a $OUTPUT_FILE
    else
        echo "  $dir does not exist" | tee -a $OUTPUT_FILE
    fi
done
echo "" | tee -a $OUTPUT_FILE

# Module information
echo "=== LOADED KERNEL MODULES (audio related) ===" | tee -a $OUTPUT_FILE
lsmod | grep -E 'snd|audio|hdmi' 2>&1 | tee -a $OUTPUT_FILE
echo "" | tee -a $OUTPUT_FILE

# PCI audio devices
echo "=== PCI AUDIO DEVICES ===" | tee -a $OUTPUT_FILE
lspci | grep -i audio 2>&1 | tee -a $OUTPUT_FILE
echo "" | tee -a $OUTPUT_FILE

# USB audio devices
echo "=== USB AUDIO DEVICES ===" | tee -a $OUTPUT_FILE
lsusb | grep -i audio 2>&1 | tee -a $OUTPUT_FILE
echo "" | tee -a $OUTPUT_FILE

# Journal logs for audio issues
echo "=== RECENT AUDIO-RELATED LOGS ===" | tee -a $OUTPUT_FILE
echo "Last 50 PipeWire/WirePlumber related messages:" | tee -a $OUTPUT_FILE
journalctl --user -u pipewire -u wireplumber --no-pager -n 50 2>&1 | tee -a $OUTPUT_FILE
echo "" | tee -a $OUTPUT_FILE

echo "==================================================" | tee -a $OUTPUT_FILE
echo "Diagnostics complete!" | tee -a $OUTPUT_FILE
echo "Output saved to: $OUTPUT_FILE" | tee -a $OUTPUT_FILE
echo "" | tee -a $OUTPUT_FILE
echo "Please share the contents of $OUTPUT_FILE for analysis." | tee -a $OUTPUT_FILE
echo "==================================================" | tee -a $OUTPUT_FILE
