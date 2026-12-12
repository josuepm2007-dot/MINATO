#!/bin/bash
TITLE="$1"
ARTIST="$2"

if [ -z "$TITLE" ] || [ -z "$ARTIST" ]; then
    echo "Esperando título y artista..."
    exit 0
fi

TITLE_ENC=$(python3 -c "import urllib.parse, sys; print(urllib.parse.quote(sys.argv[1]))" "$TITLE")
ARTIST_ENC=$(python3 -c "import urllib.parse, sys; print(urllib.parse.quote(sys.argv[1]))" "$ARTIST")

RESPONSE=$(curl -s "https://lrclib.net/api/get?artist_name=${ARTIST_ENC}&track_name=${TITLE_ENC}")

echo "$RESPONSE" | python3 -c "
import sys, json
try:
    data = json.load(sys.stdin)
    synced = data.get('syncedLyrics')
    plain = data.get('plainLyrics')
    
    if synced:
        print(synced)
    elif plain:
        print(plain)
    else:
        print('No se encontraron letras para esta canción.')
except Exception as e:
    print('Error al buscar letras.')
"
