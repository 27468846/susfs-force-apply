#!/system/bin/sh
MODDIR=${0%/*}
LOG=/data/adb/susfs_force.log
exec >>"$LOG" 2>&1
echo "=== post-fs-data $(date) ==="

RP=""
for c in /data/adb/ksu/bin/resetprop /data/adb/magisk/resetprop; do
  [ -x "$c" ] && RP="$c" && break
done
if [ -z "$RP" ]; then
  RP=$(command -v resetprop 2>/dev/null)
fi
if [ -z "$RP" ]; then
  echo "!! resetprop 未找到，属性伪装跳过"; exit 0
fi
echo "resetprop = $RP"

setp() {
  cur=$("$RP" "$1" 2>/dev/null)
  if [ "$cur" = "$2" ]; then echo "ok   $1=$cur"; return 0; fi
  out=$("$RP" -n "$1" "$2" 2>&1)
  now=$("$RP" "$1" 2>/dev/null)
  if [ "$now" = "$2" ]; then echo "SET  $1=$2 (was $cur)"; else echo "FAIL $1 want=$2 now=$now err=$out"; fi
}

setp ro.boot.verifiedbootstate green
setp vendor.boot.verifiedbootstate green
setp ro.boot.flash.locked 1
setp ro.boot.vbmeta.device_state locked
setp vendor.boot.vbmeta.device_state locked
setp ro.boot.veritymode enforcing
setp ro.boot.warranty_bit 0
setp ro.vendor.boot.warranty_bit 0
setp ro.vendor.warranty_bit 0
setp ro.warranty_bit 0
setp ro.boot.realmebootstate green
setp ro.secureboot.lockstate locked
setp sys.oem_unlock_allowed 0
setp ro.boot.vbmeta.avb_version 1.2
setp ro.boot.vbmeta.hash_alg sha256
setp ro.boot.vbmeta.size 19968
setp ro.boot.vbmeta.invalidate_on_error yes
setp ro.secure 1
setp ro.adb.secure 1
setp ro.debuggable 0
setp ro.force.debuggable 0
setp ro.build.type user
setp ro.build.tags release-keys
setp ro.crypto.state encrypted

echo "=== 回读 ==="
"$RP" ro.boot.verifiedbootstate
"$RP" ro.boot.flash.locked
"$RP" ro.boot.vbmeta.device_state
