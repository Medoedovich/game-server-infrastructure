#!/bin/bash

LOGS=/logs
cd "$LOGS" || exit 1

# Archive logs from the previous server session.
last=$(ls -t DayZServer_*.RPT 2>/dev/null | head -1)
if [ -n "$last" ]; then
  stamp=${last#DayZServer_}
  stamp=${stamp%.RPT}
  dest="$LOGS/sessions/$stamp"
  mkdir -p "$dest"
  mv -t "$dest" *.RPT *.ADM *.log *.mdmp 2>/dev/null || true
fi

# Update the reference server files.
/home/steam/steamcmd/steamcmd.sh +force_install_dir /server +login "$STEAM_USER" "$STEAM_PASS" +app_update 223350 validate +quit || exit 1

# Start the DayZ server.
cd /game
exec ./DayZServer -config=/config/Nasdara.cfg -port=2302 -profiles=/logs -dologs -adminlog -netlog -freezecheck
