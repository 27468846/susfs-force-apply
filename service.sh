#!/system/bin/sh
MODDIR=${0%/*}
LOG=/data/adb/susfs_force.log
exec >>"$LOG" 2>&1
echo "=== service $(date) arg=$1 ==="

KSUD=""
for c in /data/adb/ksu/bin/ksud /data/adb/ksud; do
  [ -x "$c" ] && KSUD="$c" && break
done
if [ -z "$KSUD" ]; then
  i=0
  while [ $i -lt 20 ]; do
    [ -x /data/adb/ksu/bin/ksud ] && KSUD=/data/adb/ksu/bin/ksud && break
    sleep 2; i=$((i+1))
  done
fi
if [ -z "$KSUD" ]; then echo "!! ksud 未找到"; exit 0; fi
echo "ksud = $KSUD"

run() {
  echo "--> susfs $*"
  out=$("$KSUD" susfs "$@" 2>&1); code=$?
  echo "    rc=$code out=$out"
}

run status
run version
run features
run enable-log 1
run enable-avc-log-spoofing 1
run hide-sus-mnts-for-non-su-procs 1

# ---- bootconfig / cmdline 伪装 ----
SPOOF=/data/adb/ksu/cmdline_or_bootconfig.txt
if [ -f "$MODDIR/disable_bootconfig_spoof" ]; then
  echo "bootconfig 伪装已按开关关闭"
else
  SRC=/proc/bootconfig
  [ -r "$SRC" ] || SRC=/proc/cmdline
  if [ -r "$SRC" ]; then
    mkdir -p /data/adb/ksu
    sed -E \
      -e 's/(verifiedbootstate|verified_boot_state)[[:space:]]*=[[:space:]]*orange/\1 = green/g' \
      -e 's/(device_state)[[:space:]]*=[[:space:]]*unlocked/\1 = locked/g' \
      -e 's/(flash\.locked)[[:space:]]*=[[:space:]]*0/\1 = 1/g' \
      -e 's/(warranty_bit)[[:space:]]*=[[:space:]]*1/\1 = 0/g' \
      "$SRC" > "$SPOOF" 2>>"$LOG"
    echo "已生成 $SPOOF（$(wc -l < "$SPOOF") 行，源 $SRC）"
    echo "改动后的关键行："
    grep -aE "verifiedbootstate|verified_boot_state|device_state|flash.locked|warranty_bit|veritymode" "$SPOOF"
    run set-cmdline-or-bootconfig "$SPOOF"
  else
    echo "!! 读不到 $SRC，跳过 bootconfig 伪装"
  fi
fi

echo "=== 复查 ==="
run status
echo "=== service 结束 $(date) ==="
