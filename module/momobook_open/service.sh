#!/system/bin/sh
# 1.5GB lz4 ZRAM（原廠有 zram0 但 disksize=0、沒開）
Z=/sys/block/zram0
LOG=/data/adb/modules/momobook_open/zram.log
if [ -e "$Z" ] && ! grep -q zram0 /proc/swaps; then
  echo 1 > $Z/reset
  echo lz4 > $Z/comp_algorithm
  echo 1610612736 > $Z/disksize
  mkswap /dev/block/zram0 > /dev/null 2>&1
  swapon /dev/block/zram0
fi
echo 100 > /proc/sys/vm/swappiness
{ date; cat /proc/swaps; } > $LOG 2>&1
