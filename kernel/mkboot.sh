#!/bin/sh
# boot image for lk2nd `fastboot boot`: mkboot.sh <out.img> <bachroot value or empty>
set -e
cd /build/mainline/out
cp bach.dtb bach-nb.dtb
B=$(fdtget bach-nb.dtb /chosen bootargs | sed -E 's/ ?bachroot=[^ ]*//g')
fdtput -t s bach-nb.dtb /chosen bootargs "$B"
gzip -9 -c Image > Image.gz; cat Image.gz bach-nb.dtb > Image.gz-dtb-nb
C="$B${2:+ bachroot=$2}"
python3 ../lk2nd-up/lk2nd/scripts/mkbootimg --kernel Image.gz-dtb-nb --ramdisk initramfs.cpio.gz \
  --base 0x80000000 --kernel_offset 0x8000 --ramdisk_offset 0x1000000 --tags_offset 0x100 \
  --pagesize 2048 --cmdline "$C" -o "$1"
echo "$1: $C"
