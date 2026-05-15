#!/usr/bin/env bash
# Part 1: Process Tree and System Info
OUT=outputs/part1.txt
mkdir -p outputs

{
  echo "=============================="
  echo " PART 1: PROCESS TREE"
  echo "=============================="
  echo ""

  echo "--- System Info (uname -a) ---"
  uname -a
  echo ""

  echo "--- CPU Count (nproc) ---"
  nproc
  echo ""

  echo "--- Full Process Tree (ps -ef --forest) ---"
  ps -ef --forest
  echo ""

  echo "--- PID of Current Bash Shell ---"
  BASH_PID=$$
  echo "Bash PID: $BASH_PID"
  echo ""

  echo "--- All Running Bash Processes ---"
  pgrep -a bash
} | tee "$OUT"

echo ""
echo "[part1] Output saved to $OUT"
