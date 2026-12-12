#!/usr/bin/env bash
d="$1"
sed 's/:/ /' /proc/net/dev | awk -v d="$d" '$1==d {print $2, $10}'
sed 's/:/ /' /proc/net/wireless | awk -v d="$d" '$1==d {v=$4; gsub(/\./,"",v); print v}'
