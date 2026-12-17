set -e
L=${L:-linux}; O=${O:-o}; cd /build/mainline/$L; export ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu-
cp ../msm8940-huawei-bach.dts arch/arm64/boot/dts/qcom/; cp ../panel-huawei-bach.c drivers/gpu/drm/panel/
grep -q huawei-bach arch/arm64/boot/dts/qcom/Makefile || sed -i '104i dtb-$(CONFIG_ARCH_QCOM)	+= msm8940-huawei-bach.dtb' arch/arm64/boot/dts/qcom/Makefile
grep -q HUAWEI_BACH drivers/gpu/drm/panel/Makefile || sed -i '/HUAWEI_AGASSI/a obj-$(CONFIG_DRM_PANEL_HUAWEI_BACH) += panel-huawei-bach.o' drivers/gpu/drm/panel/Makefile
grep -q HUAWEI_BACH drivers/gpu/drm/panel/Kconfig || sed -i '/^config DRM_PANEL_HUAWEI_AGASSI/i config DRM_PANEL_HUAWEI_BACH\n\ttristate "Huawei bach NT51021 panel"\n\tdepends on OF\n\tdepends on DRM_MIPI_DSI\n\tdepends on BACKLIGHT_CLASS_DEVICE\n' drivers/gpu/drm/panel/Kconfig
make -s O=../$O defconfig; ./scripts/kconfig/merge_config.sh -m -O ../$O ../$O/.config ../trim.config ../bach.config >/dev/null; make -s O=../$O olddefconfig
cd ../$O; while read l; do case "$l" in CONFIG_*=n|'#'*) ;; *) grep -qF -- "$l" .config || echo "MISSING $l";; esac; done < ../bach.config
cd ../$L; make -s O=../$O qcom/msm8940-huawei-bach.dtb && echo DTB OK
make -j20 O=../$O Image > ../build.log 2>&1; echo rc=$?; ls -l ../$O/arch/arm64/boot/Image
