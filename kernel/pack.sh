cd /build/mainline; sleep ${1:-0}; tail -1 b.log
mkdir -p out; cp ${O:-o}/arch/arm64/boot/Image out/; cp initramfs.cpio.gz out/; cp ${O:-o}/arch/arm64/boot/dts/qcom/msm8940-huawei-bach.dtb out/bach.dtb; cp bkexec/bkexec.ko out/
N=$(stat -c %s out/initramfs.cpio.gz)
truncate -s %4096 out/bach.dtb
dtc -q -I dtb -O dtb -p 4096 ${O:-o}/arch/arm64/boot/dts/qcom/msm8940-huawei-bach.dtb -o out/bach.dtb
fdtput -t x out/bach.dtb /chosen linux,initrd-start 0x0 0xa8000000
fdtput -t x out/bach.dtb /chosen linux,initrd-end 0x0 $(printf 0x%x $((0xa8000000+N)))
fdtput -t s out/bach.dtb /chosen bootargs "console=tty0 ignore_loglevel panic=10 clk_ignore_unused pd_ignore_unused regulator_ignore_unused rdinit=/init $EXTRA"
which fdtput; fdtget out/bach.dtb /chosen bootargs; file out/Image; od -An -tx8 -N 32 out/Image; ls -l out; sha256sum out/*
