#!/system/bin/sh
MODDIR=${0%/*}
LOG=/data/adb/susfs_force.log
exec >>"$LOG" 2>&1
echo "=== boot-completed $(date) ==="
if [ -x "$MODDIR/service.sh" ]; then sh "$MODDIR/service.sh" reapply; else sh "$MODDIR/service.sh"; fi
