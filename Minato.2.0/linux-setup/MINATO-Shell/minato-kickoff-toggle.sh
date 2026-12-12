#!/usr/bin/env bash

PID=$(pgrep -f '^/usr/bin/plasmawindowed org.kde.plasma.kickoff$' | head -n 1)

if [ -n "$PID" ]; then
    kill -TERM "$PID"
else
    /usr/bin/plasmawindowed org.kde.plasma.kickoff >/dev/null 2>&1 &
fi
