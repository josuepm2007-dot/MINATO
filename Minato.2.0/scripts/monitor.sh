#!/bin/bash

# CPU
read -r cpu u1 n1 s1 i1 w1 irq1 sirq1 st1 rest < /proc/stat
total1=$((u1+n1+s1+i1+w1+irq1+sirq1+st1))
idle1=$((i1+w1))

sleep 0.5

read -r cpu u2 n2 s2 i2 w2 irq2 sirq2 st2 rest < /proc/stat
total2=$((u2+n2+s2+i2+w2+irq2+sirq2+st2))
idle2=$((i2+w2))

dt=$((total2-total1))
di=$((idle2-idle1))
cpu_usage=0

if (( dt > 0 )); then
    cpu_usage=$(((dt-di)*100/dt))
fi

# RAM
mem_usage=$(awk '
/MemTotal:/ {total=$2}
/MemAvailable:/ {available=$2}
END {
    if (total > 0) printf "%d", (total-available)*100/total;
    else print 0
}' /proc/meminfo)

# Temperatura
temp="--"

for f in /sys/class/thermal/thermal_zone*/type; do
    if [ -r "$f" ] && [ "$(cat "$f" 2>/dev/null)" = "TCPU" ]; then
        t="${f%type}temp"
        if [ -r "$t" ]; then
            value=$(cat "$t" 2>/dev/null)
            if [[ "$value" =~ ^[0-9]+$ ]]; then
                temp=$((value / 1000))
            fi
        fi
        break
    fi
done

# Batería
battery=$(cat /sys/class/power_supply/BAT0/capacity 2>/dev/null || echo "--")
charging=$(cat /sys/class/power_supply/BAT0/status 2>/dev/null || echo "Unknown")

# Wi-Fi y señal
wifi_data=$(nmcli -t -f IN-USE,SIGNAL,SSID dev wifi 2>/dev/null |
    awk -F: '$1=="*" {print $2 "|" $3; exit}')

if [ -n "$wifi_data" ]; then
    signal="${wifi_data%%|*}"
    wifi="${wifi_data#*|}"
else
    wifi="Desconectado"
    signal=0
fi

# Volumen
volume=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null |
    awk '{printf "%d", $2*100}')

[ -z "$volume" ] && volume="--"

printf '%s|%s|%s|%s|%s|%s|%s|%s\n' \
    "$cpu_usage" "$mem_usage" "$temp" "$battery" \
    "$wifi" "$signal" "$charging" "$volume"
