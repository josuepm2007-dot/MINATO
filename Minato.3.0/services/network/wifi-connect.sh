#!/usr/bin/env bash
ssid="$1"
pass="$2"
if [ -n "$pass" ]; then
  nmcli connection delete id "$ssid" >/dev/null 2>&1
  out=$(nmcli --wait 25 dev wifi connect "$ssid" password "$pass" 2>&1); rc=$?
  if [ $rc -ne 0 ]; then nmcli connection delete id "$ssid" >/dev/null 2>&1; fi
else
  out=$(nmcli --wait 25 connection up id "$ssid" 2>&1); rc=$?
  if [ $rc -ne 0 ]; then out=$(nmcli --wait 25 dev wifi connect "$ssid" 2>&1); rc=$?; fi
fi
if [ $rc -eq 0 ]; then
  echo "OK"
elif echo "$out" | grep -qiE "secrets|password|802-1x"; then
  echo "ERR:password"
else
  echo "ERR:other"
fi
