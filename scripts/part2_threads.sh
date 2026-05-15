#!/usr/bin/env bash
# Part 2: Thread Inspection via /proc
OUT=outputs/part2.txt
mkdir -p outputs

{
  echo "=============================="
  echo " PART 2: THREADS"
  echo "=============================="
  echo ""

  echo "--- Starting stress --cpu 4 in background ---"
  stress --cpu 4 &
  STRESS_PID=$!
  echo "stress launched with PID: $STRESS_PID"
  sleep 1   # let stress spin up
  echo ""

  echo "--- Thread listing (ps -eLf | grep stress) ---"
  ps -eLf | grep stress | grep -v grep
  echo ""

  echo "--- /proc Thread count for PID $STRESS_PID ---"
  PROC_PID=$(pgrep stress | head -1)
  echo "Inspecting /proc/$PROC_PID/status:"
  cat /proc/"$PROC_PID"/status | grep -i threads
  echo ""

  echo "--- Full /proc/$PROC_PID/status ---"
  cat /proc/"$PROC_PID"/status
  echo ""

  echo "--- Killing stress (PID $STRESS_PID) ---"
  kill "$STRESS_PID" 2>/dev/null
  sleep 1
  echo "stress killed."
} | tee "$OUT"

echo ""
echo "[part2] Output saved to $OUT"
