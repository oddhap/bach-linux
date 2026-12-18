# bach-linux

postmarketOS (Plasma Mobile) on the Huawei MediaPad M3 Lite 10 Wi-Fi
(BAH-W09, "bach", MSM8940) with a mainline Linux 7.3 kernel.

The kernel lives in [oddhap/linux](https://github.com/oddhap/linux), branch
`huawei-bach` (msm89x7-mainline 7.3 plus bach device tree, panel driver,
charger and PON fixes, `arch/arm64/configs/bach.config`). This repository
holds everything around it: the boot chain, the initramfs, the rootfs build
and the device glue in userspace.

## Status

Works: display, touch, GPU (freedreno), Wi-Fi, Bluetooth, speakers (4x
TAS2560) and headphones with automatic jack switching, s2idle suspend with
power key wake, auto-rotation and ambient light (via the ADSP sensor
manager), automatic brightness, charging with the charge LED, wall clock kept
across boots, CPU idle states in both clusters, zram swap.

Not done: microphones and headset buttons (untested), suspend power draw
(unmeasured), wall charger detection (only tested on a computer port),
cameras, fingerprint reader, compass. Wi-Fi receive on 5 GHz is very slow
(1-2 Mbit/s, wcn36xx); 2.4 GHz works (40-50 Mbit/s), so lock the connection
to it: `nmcli con modify <name> 802-11-wireless.band bg`.

## Layout

| Path | What |
| --- | --- |
| `kernel/b.sh`, `kernel/trim.config` | configure and build the kernel tree (`bach.config` is in the kernel tree) |
| `kernel/pack.sh`, `kernel/mkboot.sh` | DTB with initrd/bootargs, Android boot image for lk2nd |
| `initramfs/init` | minimal initramfs: USB network + telnet for debugging, `bachroot=PARTLABEL=<name>` switch_root |
| `lk2nd/` | lk2nd device tree for bach (add it to `lk2nd/device/dts/msm8952/rules.mk`) |
| `rootfs/mkpm.sh` | bootstrap the postmarketOS v26.06 rootfs (run as root, `sh mkpm.sh plasma postmarketos-ui-plasma-mobile`) |
| `rootfs/overlay/` | files copied on top of the rootfs (below) |
| `tools/rbt.c` | reboot with a reboot-mode argument (`rbt recovery` lands in lk2nd fastboot) |

### rootfs overlay

- `etc/asound.conf`, `etc/pipewire/…/50-bach.conf`, `etc/wireplumber/…/50-bach.conf`:
  fixed PipeWire sinks "Høyttalere" (speakers, both TAS2560 pairs) and
  "Hodetelefoner"; ACP is off for the card. The sinks must be S16LE (S24 is
  silent).
- `usr/local/sbin/bach-jack` + `etc/init.d/bach-jack`: follows the headphone
  jack, sets the mixer routes and the default sink.
- `usr/local/sbin/bach-sensors` + `etc/init.d/bach-sensors`: talks QMI to the
  ADSP sensor manager (QRTR service 256), feeds the accelerometer into a
  uinput device for iio-sensor-proxy and writes ambient light to
  `/run/bach/lux`. Needs `/lib/firmware/qcom/sensors/sns.reg`, a copy of
  `sensors/sns.reg` from the device's own persist partition (not included).
- `usr/local/bin/bach-autobrightness` + XDG autostart: brightness curve from
  lux via `org.kde.ScreenBrightness`; manual changes become an offset.
  `~/.config/bach-autobrightness-off` disables it.
- `usr/local/sbin/bach-rtc` + `etc/init.d/bach-rtc`: the PMIC RTC cannot be
  set from Linux, so the offset to real time is stored in
  `/var/lib/bach/rtc-offset` and applied at boot.
- `etc/local.d/`: start the remoteprocs, USB gadget network (debug telnet on
  172.16.42.1), Wi-Fi/BT MAC addresses from the device's own oeminfo.
- `usr/share/deviceinfo/deviceinfo`: minimal pmOS deviceinfo, needed by
  `postmarketos-zram-swap` (and other pmOS scripts).
- `etc/NetworkManager/`: keep MAC addresses, leave `usb0` alone, restart
  chrony when a connection comes up.

## Kernel modules

The kernel is mostly built in. After changing the kernel config, copy
`modules.builtin` and `modules.builtin.modinfo` from the build directory to
`/lib/modules/<release>/` on the device and run `depmod -a`; otherwise
`modprobe` of a built-in driver (e.g. zram) fails.

## Boot chain

`boot` partition: lk2nd (built with autoboot) padded to 512 KiB, followed by
an Android boot image of the kernel with `bachroot=PARTLABEL=userdata`;
`userdata` holds the ext4 rootfs. `recovery` holds an lk2nd that always
stays in fastboot, for testing kernels with `fastboot boot`.
Huawei's own fastboot does not support `fastboot boot`.

Board-specific data (persist, oeminfo, MAC addresses, sns.reg) stays on the
device and is not part of this repository.
