#!/usr/bin/env bash
if [ "$1" = "rescan" ]; then
  nmcli dev wifi rescan >/dev/null 2>&1
  sleep 2
fi
nmcli -t -f NAME,TYPE connection show 2>/dev/null | awk -F: '$2=="802-11-wireless"{print "SAVED:"$1}'
nmcli -t -f IN-USE,SIGNAL,FREQ,SECURITY,SSID dev wifi list --rescan no 2>/dev/null | sed 's/^/NET:/'
