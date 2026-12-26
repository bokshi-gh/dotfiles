#!/bin/bash

get_wifi() {
    nmcli -t -f TYPE,STATE,CONNECTION device |
        awk -F: '$1 == "wifi" && $2 == "connected" {print $3; exit}'
}

last=$(get_wifi)

nmcli monitor | while read -r _; do
    current=$(get_wifi)

    if [[ -n "$current" && "$current" != "$last" ]]; then
        notify-send "Wi-Fi Connected" "Connected to \"$current\"."
    elif [[ -z "$current" && -n "$last" ]]; then
        notify-send "Wi-Fi Disconnected" "Disconnected from \"$last\"."
    fi

    last="$current"
done
