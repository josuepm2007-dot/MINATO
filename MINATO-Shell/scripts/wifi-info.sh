#!/usr/bin/env bash
radio=$(nmcli radio wifi 2>/dev/null)
dev=$(nmcli -t -f DEVICE,TYPE device 2>/dev/null | awk -F: '$2=="wifi"{print $1; exit}')
state=$(nmcli -t -f DEVICE,STATE device 2>/dev/null | awk -F: -v d="$dev" '$1==d{print $2; exit}')
echo "radio=$radio"
echo "dev=$dev"
echo "state=$state"
case "$state" in
  connected*)
    line=$(nmcli -t -f IN-USE,SIGNAL,FREQ,SSID dev wifi list ifname "$dev" --rescan no 2>/dev/null | grep '^\*:' | head -n1)
    IFS=: read -r _ sig freq ssid <<< "$line"
    ssid=$(printf '%s' "$ssid" | sed 's/\\:/:/g')
    conn=$(nmcli -t -f GENERAL.CONNECTION dev show "$dev" 2>/dev/null | cut -d: -f2-)
    echo "ssid=$ssid"
    echo "signal=$sig"
    echo "freq=${freq%% *}"
    echo "conn=$conn"
    echo "auto=$(nmcli -g connection.autoconnect connection show "$conn" 2>/dev/null)"
    ;;
esac
