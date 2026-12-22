#!/bin/bash

# This path is needed for Steam libraries.
export LD_LIBRARY_PATH="$(pwd)/linux64:$LD_LIBRARY_PATH"

mkdir -p ./logs

LOG_FILE="./logs/server-$(date +%Y-%m-%d-%H-%M-%S).log"

# Start Nuclear Option dedicated server.
./NuclearOptionServer.x86_64 \
    -logFile "$LOG_FILE" \
    -limitframerate 60 &

SERVER_PID=$!

# Forward the game log to Docker stdout.
tail -n +1 -F "$LOG_FILE" &
TAIL_PID=$!

cleanup() {
    kill "$TAIL_PID" 2>/dev/null || true
    kill "$SERVER_PID" 2>/dev/null || true
    wait "$TAIL_PID" 2>/dev/null || true
    wait "$SERVER_PID" 2>/dev/null || true
}

trap cleanup TERM INT

wait "$SERVER_PID"
SERVER_STATUS=$?

kill "$TAIL_PID" 2>/dev/null || true
wait "$TAIL_PID" 2>/dev/null || true

exit "$SERVER_STATUS"
