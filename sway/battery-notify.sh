#!/bin/bash

if [[ -f /sys/class/power_supply/BAT0/capacity ]]; then
    battery_path="/sys/class/power_supply/BAT0"
elif [[ -f /sys/class/power_supply/BAT1/capacity ]]; then
    battery_path="/sys/class/power_supply/BAT1"
else
    exit 0
fi

last_level=$(cat "$battery_path/capacity")
last_ac=$(cat /sys/class/power_supply/ACAD/online)

while true; do
    battery=$(cat "$battery_path/capacity")
    status=$(cat "$battery_path/status")
    ac=$(cat /sys/class/power_supply/ACAD/online)

    if [[ "$ac" != "$last_ac" ]]; then
        if [[ "$ac" == "1" ]]; then
            notify-send \
                "Charger Connected" \
                "Power adapter plugged in"
        else
            notify-send \
                "Charger Disconnected" \
                "Power adapter unplugged"
        fi
    fi

    if [[ "$status" == "Discharging" ]]; then

        if (( battery <= 20 && last_level > 20 )); then
            notify-send -u critical -t 5000 \
                "Low Battery" \
                "Battery is at ${battery}%"
        fi

        if (( battery <= 10 && last_level > 10 )); then
            notify-send -u critical -t 5000 \
                "Very Low Battery" \
                "Battery is at ${battery}%"
        fi

        if (( battery <= 5 && last_level > 5 )); then
            notify-send -u critical \
                "Critical Battery" \
                "Battery is at ${battery}%. System may shut down soon."
        fi
    fi

    if (( battery == 100 && last_level < 100 )); then
        notify-send \
            "Battery Full" \
            "Battery is fully charged"
    fi

    last_level=$battery
    last_ac=$ac

    sleep 3
done
