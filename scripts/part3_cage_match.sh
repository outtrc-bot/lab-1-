#!/usr/bin/env bash
# Part 3: CPU Cage Match — two stress workers pinned to Core 0, one reniced
OUT=outputs/part3.txt
mkdir -p outputs

{
  echo "=============================="
  echo " PART 3: CAGE MATCH"
  echo "=============================="
  echo ""

  echo "--- Launching two stress --cpu 1 workers ---"
  stress --cpu 1 &
  PID1=$!
  stress --cpu 1 &
  PID2=$!
  echo "PID1 (will be reniced): $PID1"
  echo "PID2 (normal):          $PID2"
  sleep 1   # let processes start
  echo ""

  echo "--- Pinning both PIDs to Core 0 with taskset ---"
  taskset -p 0x1 "$PID1"
  taskset -p 0x1 "$PID2"
  echo ""

  echo "--- Renice PID1 ($PID1) to nice value 19 (lowest priority) ---"
  renice 19 -p "$PID1"
  echo ""

  echo "--- Sleeping 3 seconds to let scheduler act ---"
  sleep 3
  echo ""

  echo "--- Snapshot: ps -o pid,ni,pcpu,comm for both PIDs ---"
  ps -o pid,ni,pcpu,comm -p "$PID1,$PID2"
  echo ""

  echo "--- Verifying CPU affinity ---"
  echo "PID1 ($PID1) affinity:"
  taskset -p "$PID1"
  echo "PID2 ($PID2) affinity:"
  taskset -p "$PID2"
  echo ""

  echo "--- Killing both stress workers ---"
  kill "$PID1" "$PID2" 2>/dev/null
  wait "$PID1" "$PID2" 2>/dev/null
  echo "Both stress workers killed."
} | tee "$OUT"

echo ""
echo "[part3] Output saved to $OUT"
