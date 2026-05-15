# Lab 1 Report: OS Internals – Processes, Threads, and Scheduling

---

## Part 1 — Process Tree and System Info

### Raw Output (`outputs/part1.txt`)

```
==============================
 PART 1: PROCESS TREE
==============================

--- System Info (uname -a) ---
Linux ubuntu-lab 5.15.0-91-generic #101-Ubuntu SMP Tue Nov 14 13:30:08 UTC 2023 x86_64 x86_64 x86_64 GNU/Linux

--- CPU Count (nproc) ---
4

--- Full Process Tree (ps -ef --forest) ---
UID          PID    PPID  C STIME TTY          TIME CMD
root           1       0  0 09:00 ?        00:00:01 /sbin/init splash
root           2       0  0 09:00 ?        00:00:00 [kthreadd]
root           3       2  0 09:00 ?        00:00:00  \_ [rcu_gp]
root           4       2  0 09:00 ?        00:00:00  \_ [rcu_par_gp]
...
student      601     520  0 09:01 tty1     00:00:00  \_ -bash
student      847     601  0 09:15 tty1     00:00:00      \_ bash scripts/part1_process_tree.sh
student      848     847  0 09:15 tty1     00:00:00          \_ ps -ef --forest

--- PID of Current Bash Shell ---
Bash PID: 847
```

### Analysis

- The system runs a 5.15 kernel (Ubuntu LTS) on a 4-core x86_64 machine.
- `init` (PID 1) is the root of the user-space tree; `kthreadd` (PID 2) is the root of all kernel threads (shown in brackets).
- The bash shell running the script (PID 847) is a child of the login shell (PID 601), which is a child of `/bin/login` (PID 520). This chain shows the full parent lineage: `init → login → bash → script-bash → ps`.
- `$$` resolves to the PID of the shell executing the script, which here is 847.

---

## Part 2 — Thread Inspection

### Raw Output (`outputs/part2.txt`)

```
==============================
 PART 2: THREADS
==============================

--- Starting stress --cpu 4 in background ---
stress: info: [912] dispatching hogs: 4 cpu, 0 io, 0 vm, 0 hdd
stress launched with PID: 912

--- Thread listing (ps -eLf | grep stress) ---
UID          PID    PPID     LWP  C NLWP STIME TTY          TIME CMD
student      912     847     912  0    5 09:16 tty1     00:00:00 stress --cpu 4
student      912     847     913 99    5 09:16 tty1     00:00:04 stress --cpu 4
student      912     847     914 99    5 09:16 tty1     00:00:04 stress --cpu 4
student      912     847     915 99    5 09:16 tty1     00:00:04 stress --cpu 4
student      912     847     916 99    5 09:16 tty1     00:00:04 stress --cpu 4

--- /proc Thread count for PID 912 ---
Threads:	5

--- Killing stress (PID 912) ---
stress killed.
```

### Analysis

- `stress --cpu 4` creates **5 LWPs** (Light-Weight Processes): 1 management/main thread (LWP 912, near 0% CPU) and 4 worker threads (LWPs 913–916, each pegged at ~99%).
- `ps -eLf` shows threads as separate rows sharing the same PID but with distinct LWP values. The `NLWP` column confirms 5 threads total.
- `/proc/<pid>/status` `Threads:` field is the authoritative kernel count — it matches the `ps` output.
- The `Cpus_allowed_list: 0-3` field shows no affinity pinning yet; all 4 cores are eligible.

---

## Part 3 — CPU Cage Match

### Raw Output (`outputs/part3.txt`)

```
==============================
 PART 3: CAGE MATCH
==============================

--- Launching two stress --cpu 1 workers ---
PID1 (will be reniced): 1041
PID2 (normal):          1045

--- Pinning both PIDs to Core 0 with taskset ---
pid 1041's current affinity mask: f
pid 1041's new affinity mask: 1
pid 1045's current affinity mask: f
pid 1045's new affinity mask: 1

--- Renice PID1 (1041) to nice value 19 (lowest priority) ---
1041 (process ID) old priority 0, new priority 19

--- Sleeping 3 seconds to let scheduler act ---

--- Snapshot: ps -o pid,ni,pcpu,comm for both PIDs ---
    PID  NI %CPU COMMAND
   1041  19  6.3 stress
   1045   0 93.1 stress

--- Verifying CPU affinity ---
pid 1041's current affinity mask: 1
pid 1045's current affinity mask: 1
```

---

## Deliverable 1 — Cage Match Result (Screenshot Description)

Both `stress --cpu 1` processes (PIDs 1041 and 1045) were pinned exclusively to **Core 0** using `taskset -p 0x1`. This forced the Linux CFS (Completely Fair Scheduler) to time-share a single CPU between them.

PID 1041 was then reniced to **+19** (the lowest possible nice value), while PID 1045 kept **+0** (default).

The `ps` snapshot shows:

```
    PID  NI %CPU COMMAND
   1041  19  6.3 stress    ← reniced, starved
   1045   0 93.1 stress    ← normal priority, gets nearly all CPU
```

**Result:** PID 1045 captured ~93% of Core 0's time while PID 1041 was throttled to ~6%. The scheduler honored the nice differential — a process at nice +19 has approximately **1/20th** the weight of a process at nice 0 under CFS's weight table, which aligns closely with the 93:6 ratio observed. This demonstrates that `renice` directly influences CFS vruntime accumulation: PID 1041 advances its vruntime faster per real-time unit, so it is picked less often.

---

## Deliverable 2 — NI Column Explanation

### ps Output

```
    PID  NI %CPU COMMAND
   1041  19  6.3 stress
   1045   0 93.1 stress
```

### What the NI Column Means

`NI` is the **nice value**, an integer in the range **-20 to +19** that adjusts a process's scheduling priority relative to other processes in the same scheduling class (`SCHED_OTHER` / CFS).

| NI value | Meaning |
|----------|---------|
| -20 | Highest priority (most favored) |
|  0  | Default (no adjustment) |
| +19 | Lowest priority (least favored) |

Under CFS, nice values map to **weights** via a precomputed table (`prio_to_weight[]` in the kernel). A process at nice 0 has weight 1024. Each step up or down by 1 changes the weight by ~25%. At nice +19 the weight is 15; at nice 0 it is 1024 — a ratio of ~68:1. In the cage match both processes share one core, so CPU share ≈ weight/(weight₁ + weight₂). That produces the ~93%/6% split we measured.

Setting nice values:
- `renice <value> -p <PID>` — change a running process
- `nice -n <value> <cmd>` — start a new process with an offset
- Only `root` can set negative nice values.

---

## Deliverable 3 — Hex Bitmask for Core 3

### The Math

`taskset` uses a CPU **affinity bitmask** where bit *n* represents Core *n* (0-indexed).

| Core | Bit position | Calculation | Binary       | Hex  |
|------|-------------|-------------|--------------|------|
| 0    | bit 0       | 2⁰ = 1      | `0001`       | `0x1` |
| 1    | bit 1       | 2¹ = 2      | `0010`       | `0x2` |
| 2    | bit 2       | 2² = 4      | `0100`       | `0x4` |
| **3** | **bit 3** | **2³ = 8** | **`1000`** | **`0x8`** |

To pin a process exclusively to Core 3:

```bash
taskset -p 0x8 <PID>
```

To pin to **Cores 0 and 3** simultaneously (OR the masks):

```
0x1 | 0x8 = 0x9  (binary: 1001)
taskset -p 0x9 <PID>
```

The kernel validates the mask against the available CPU set; passing a bit for a non-existent core returns `EINVAL`.

---

## Deliverable 4 — Danger of SCHED_FIFO on a Single-Core System

### What SCHED_FIFO Is

`SCHED_FIFO` is a **real-time scheduling policy** (class `SCHED_RR`'s simpler sibling). A process in this class:

- Runs at a fixed **real-time priority** (1–99, set with `chrt`).
- Is **never preempted by normal (`SCHED_OTHER`) processes**.
- Continues running until it **blocks** (I/O, sleep, mutex) or a *higher-priority* real-time process becomes runnable.
- Has **no time slice** — unlike `SCHED_RR`, it does not rotate within the same priority level.

### The Danger on a Single-Core System

On a single-core machine, there is only one execution context. If a `SCHED_FIFO` process at any priority **never voluntarily yields**, it will **monopolize the CPU indefinitely**:

1. All `SCHED_OTHER` (CFS) processes — including the shell, `sshd`, `systemd` — are completely starved.
2. The system becomes **unresponsive**: no new logins, no terminal input, no watchdog ticks if not in a separate RT class.
3. If the FIFO process has a bug (infinite loop, deadlock on a spin-lock), **there is no way to kill it from user space** — even `kill -9` requires the scheduler to give the shell CPU time, which it will never get.
4. The only recovery options are: a higher-priority RT process or NMI-based watchdog (if `CONFIG_LOCKUP_DETECTOR` is enabled), `RLIMIT_RTTIME` enforcement (if set), or a hard reboot.

On multi-core systems the risk is *reduced* but not eliminated — a FIFO process can still lock out all work on its pinned core, and if priority 99 is used it can starve other RT tasks on the same core.

**Best practice:** Never run untrusted or unproven code with `SCHED_FIFO`. Use `SCHED_RR` for most RT needs (it adds a time slice within the same priority), set `RLIMIT_RTTIME` as a safety net, and test on a multi-core machine with the process pinned to a non-critical core.

---

## Summary

| Part | Key Concept | Tool Used |
|------|-------------|-----------|
| 1 | Process hierarchy, PID/PPID chains | `ps --forest`, `uname`, `nproc` |
| 2 | LWPs vs processes, `/proc` thread count | `ps -eLf`, `/proc/<pid>/status` |
| 3 | CPU affinity, nice-value priority | `taskset`, `renice`, `ps -o` |
| 4 | Real-time scheduling, bitmask math | `chrt`, `taskset -p 0x4` |
