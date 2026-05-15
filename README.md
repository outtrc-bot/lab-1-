# Lab 1: OS Internals – Processes, Threads, and Scheduling

## Overview

This lab explores Linux process management, threading, CPU scheduling, and kernel-level controls. It covers process tree inspection, thread-level analysis via `/proc`, CPU affinity pinning with `taskset`, priority manipulation with `renice`, and real-time scheduling policies with `chrt`.

## Usage

All scripts live in `scripts/` and must be run on a Linux system with `stress` installed (`apt install stress`). Each script saves its output automatically to `outputs/`.

```bash
# Run all parts in sequence
bash scripts/part1_process_tree.sh
bash scripts/part2_threads.sh
bash scripts/part3_cage_match.sh
bash scripts/part4_advanced.sh
```

> **Note:** `part4_advanced.sh` requires `sudo` for `taskset -p` and `chrt`. Run as root or with appropriate privileges.

## Deliverables

| # | Description |
|---|-------------|
| 1 | Screenshot / output of the cage match (`ps` snapshot showing CPU time split between two stress processes pinned to Core 0) |
| 2 | `ps` output with NI column explained |
| 3 | Hex bitmask calculation for Core 3 affinity |
| 4 | Written explanation of the dangers of `SCHED_FIFO` on a single-core system |

Full analysis and deliverable answers are in [`report/lab1_report.md`](report/lab1_report.md).
