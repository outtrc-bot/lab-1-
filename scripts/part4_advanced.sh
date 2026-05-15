#!/usr/bin/env bash
# Part 4: Advanced — CPU pinning to Core 2, FIFO real-time scheduling
# Requires sudo for taskset -p and chrt --pid
OUT=outputs/part4.txt
mkdir -p outputs

{
  echo "=============================="
  echo " PART 4: ADVANCED SCHEDULING"
  echo "=============================="
  echo ""

  echo "--- Launching a background stress process to pin ---"
  stress --cpu 1 &
  TARGET_PID=$!
  echo "Target PID: $TARGET_PID"
  sleep 1
  echo ""

  echo "--- Pinning PID $TARGET_PID to Core 2 (bitmask 0x4 = 2^2) ---"
  sudo taskset -p 0x4 "$TARGET_PID"
  echo ""

  echo "--- Verifying CPU affinity ---"
  taskset -p "$TARGET_PID"
  echo ""

  echo "--- Current scheduling policy before chrt ---"
  chrt -p "$TARGET_PID"
  echo ""

  echo "--- Setting PID $TARGET_PID to SCHED_FIFO priority 50 ---"
  sudo chrt -f --pid 50 "$TARGET_PID"
  echo ""

  echo "--- Verifying scheduling policy after chrt ---"
  chrt -p "$TARGET_PID"
  echo ""

  echo "--- /proc/$TARGET_PID/status ---"
  cat /proc/"$TARGET_PID"/status
  echo ""

  echo "--- Killing target process ---"
  kill "$TARGET_PID" 2>/dev/null
  wait "$TARGET_PID" 2>/dev/null
  echo "Process killed."
} | tee "$OUT"

echo ""
echo "[part4] Output saved to $OUT"
