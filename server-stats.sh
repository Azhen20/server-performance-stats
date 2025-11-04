#!/usr/bin/env bash
set -euo pipefail

banner() {
  echo "============================================"
  echo "           SERVER PERFORMANCE STATS"
  echo "============================================"
  echo "Date & Time: $(date)"
  echo "Hostname: $(hostname)"
  echo "============================================"
}

cpu_usage() {
  echo "  CPU Usage:"
  read cpu a b c d e f g h i j < /proc/stat
  prev_idle=$d
  prev_total=$((a+b+c+d+e+f+g+h+i+j))
  sleep 1
  read cpu a b c d e f g h i j < /proc/stat
  idle=$d
  total=$((a+b+c+d+e+f+g+h+i+j))
  diff_idle=$((idle - prev_idle))
  diff_total=$((total - prev_total))

  awk -v di="$diff_idle" -v dt="$diff_total" 'BEGIN {
    used = (dt - di) * 100.0 / dt;
    idlep = di * 100.0 / dt;
    printf("    Used: %.2f%% | Idle: %.2f%%\n", used, idlep);
  }'
  echo
}

mem_usage() {
  echo "  Memory Usage:"
  read _ total used free shared buff_cache available < <(free -m | awk "/^Mem:/ {print \$1, \$2, \$3, \$4, \$5, \$6, \$7}")
  awk -v t="$total" -v u="$used" -v f="$free" 'BEGIN {
    perc = (u * 100.0) / t;
    printf("    Total: %d MiB | Used: %d MiB | Free: %d MiB | Used: %.2f%%\n", t, u, f, perc);
  }'
  echo
}

disk_usage() {
  echo "  Disk Usage:"
  read _ size used avail usep mount < <(df -B1 --total | awk "/^total/ {print \$1, \$2, \$3, \$4, \$5, \$6}")
  awk -v s="$size" -v u="$used" -v a="$avail" -v p="$usep" 'BEGIN {
    to_gib = 1024.0*1024.0*1024.0;
    printf("    Total: %.2f GiB | Used: %.2f GiB | Free: %.2f GiB | Used: %s\n", s/to_gib, u/to_gib, a/to_gib, p);
  }'
  echo
}

top_cpu() {
  echo "  Top 5 Processes by CPU Usage:"
  ps -eo pid,comm,%cpu --sort=-%cpu | head -n 6
  echo
}

top_mem() {
  echo "  Top 5 Processes by Memory Usage:"
  ps -eo pid,comm,%mem --sort=-%mem | head -n 6
  echo
}

extras() {
  echo "============================================"
  echo "           ADDITIONAL SERVER INFO"
  echo "============================================"
  echo "  OS Version:"
  grep PRETTY_NAME /etc/os-release | cut -d= -f2 | tr -d '"'
  echo
  echo "  Uptime:"
  uptime -p || uptime
  echo
  echo "  Load Average:"
  awk -F'load average: ' 'NF>1{print $2}' <(uptime)
  echo
  echo "  Logged In Users:"
  who | awk '{print $1}' | sort | uniq | sed 's/^/    - /'
  echo
  echo "  Failed Login Attempts (root only):"
  [[ $EUID -eq 0 ]] && lastb | head -n 10 || echo "    (Run with sudo)"
  echo
}

main() {
  banner
  cpu_usage
  mem_usage
  disk_usage
  top_cpu
  top_mem
  extras
}

main
