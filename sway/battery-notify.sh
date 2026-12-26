#!/bin/bash

POWER_SUPPLY="/sys/class/power_supply"

# Detect battery
if [[ -f "$POWER_SUPPLY/BAT0/capacity" ]]; then
    battery_path="$POWER_SUPPLY/BAT0"
elif [[ -f "$POWER_SUPPLY/BAT1/capacity" ]]; then
    battery_path="$POWER_SUPPLY/BAT1"
else
    exit 0
fi

# Detect AC adapter
if [[ -f "$POWER_SUPPLY/ACAD/online" ]]; then
    ac_path="$POWER_SUPPLY/ACAD/online"
else
    ac_path=""
    for adapter in "$POWER_SUPPLY"/*; do
        if [[ -f "$adapter/online" ]]; then
            ac_path="$adapter/online"
            break
        fi
    done
fi

# Prevent multiple instances
exec 9>/tmp/battery-notify.lock
flock -n 9 || exit 0

# Initial values
last_level=$(cat "$battery_path/capacity")
last_status=$(cat "$battery_path/status")
last_ac=0

if [[ -n "$ac_path" ]]; then
    last_ac=$(cat "$ac_path")
fi

check_battery() {
    local battery status ac

    battery=$(cat "$battery_path/capacity")
    status=$(cat "$battery_path/status")

    ac="$last_ac"
    if [[ -n "$ac_path" ]]; then
        ac=$(cat "$ac_path")
    fi

    # Charger connected/disconnected
    if [[ "$ac" != "$last_ac" ]]; then
        if [[ "$ac" == "1" ]]; then
            notify-send "Charger Connected" \
                "Power adapter plugged in."
        else
            notify-send "Charger Disconnected" \
                "Power adapter unplugged."
        fi
    fi

    # Battery thresholds
    if [[ "$status" == "Discharging" ]]; then

        if (( battery <= 20 && last_level > 20 )); then
            notify-send "Low Battery" \
                "Battery is at ${battery}%."
        fi

        if (( battery <= 10 && last_level > 10 )); then
            notify-send -u critical "Very Low Battery" \
                "Battery is at ${battery}%."
        fi

        if (( battery <= 5 && last_level > 5 )); then
            notify-send -u critical "Critical Battery" \
                "Battery is at ${battery}%. System may shut down soon."
        fi
    fi

    # Battery fully charged
    if (( battery == 100 && last_level < 100 )); then
        notify-send "Battery Full" \
            "Battery is fully charged."
    fi

    last_level=$battery
    last_status=$status
    last_ac=$ac
}

# Listen for kernel power-supply events
udevadm monitor --kernel --subsystem-match=power_supply |
while IFS= read -r event; do
    if [[ "$event" == *"change"* ]]; then
        check_battery
    fi
done
