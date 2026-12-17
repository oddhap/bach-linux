#!/bin/sh
# Bootstrap postmarketOS v26.06 (Alpine 3.24) aarch64 rootfs with one UI for bach.
# usage (as root on the VM): sh mkpm.sh <name> <ui-package>
set -e
N=$1; UI=$2
cd /build/mainline/nemo
R=/build/mainline/nemo/$N
A=https://dl-cdn.alpinelinux.org/alpine/v3.24
P=https://mirror.postmarketos.org/postmarketos/v26.06
rm -rf $R; mkdir -p $R/etc/apk
printf '%s\n%s/main\n%s/community\n' $P $A $A > $R/etc/apk/repositories
APK="/build/mainline/gnome/sbin/apk.static --arch aarch64 --allow-untrusted --root $R"
$APK -U --initdb add alpine-base alpine-keys postmarketos-keys
cp /etc/resolv.conf $R/etc/resolv.conf
for d in proc sys dev; do mkdir -p $R/$d; mount --bind /$d $R/$d; done
trap 'for d in dev sys proc; do umount -l $R/$d 2>/dev/null; done' EXIT
chroot $R /sbin/apk add --no-progress postmarketos-base $UI $UI-openrc \
  mesa-dri-gallium mesa-vulkan-freedreno networkmanager networkmanager-wifi \
  polkit-elogind bluez bluez-btmgmt busybox-extras alsa-utils iw wireless-regdb e2fsprogs f2fs-tools \
  font-noto postmarketos-base-ui-audio-backend-pipewire python3 iio-sensor-proxy || true
# pmbootstrap installs these "_pmb_recommends" (not apk deps); tablet: no dialer/SMS/contacts
EXTRA=""
case "$UI" in
postmarketos-ui-plasma-mobile) EXTRA="discover discover-backend-flatpak flatpak breeze-gtk kde-gtk-config
  plasma-keyboard postmarketos-artwork-wallpapers tuned-ppd xdg-user-dirs dolphin kclock krecorder
  kweather plasma-camera plasma-mobile-sounds qmlkonsole ttyescape alligator audiotube elisa itinerary
  kalgebra kalk kasts kdeconnect keysmith postmarketos-ui-plasma-mobile-web" ;;
esac
[ -n "$EXTRA" ] && chroot $R /sbin/apk add --no-progress $EXTRA || true
# ADSP sensor registry (device data from persist sensors/sns.reg, kept on the build VM only)
[ -f /build/mainline/sns.reg ] && install -D -m644 /build/mainline/sns.reg $R/lib/firmware/qcom/sensors/sns.reg
chroot $R /bin/sh -c '
for s in devfs dmesg mdev; do rc-update del $s sysinit 2>/dev/null; done
for s in udev udev-trigger udev-settle; do rc-update -q add $s sysinit; done
for s in hostname bootmisc modules sysctl localmount syslog; do rc-update -q add $s boot; done
for s in killprocs mount-ro savecache; do rc-update -q add $s shutdown; done
for s in dbus elogind networkmanager bluetooth local; do rc-update -q add $s default; done
for s in tinydm gdm; do [ -e /etc/init.d/$s ] && rc-update -q add $s default; done
# bach-jack comes with the ovpm overlay (may be copied in later); tuned-ppd from EXTRA
ln -sf /etc/init.d/bach-jack /etc/runlevels/default/bach-jack
ln -sf /etc/init.d/bach-sensors /etc/runlevels/default/bach-sensors
ln -sf /usr/share/zoneinfo/Europe/Oslo /etc/localtime
ln -sf /etc/init.d/bach-rtc /etc/runlevels/boot/bach-rtc
[ -e /etc/init.d/tuned-ppd ] && rc-update -q add tuned-ppd default
echo bach > /etc/hostname
id user >/dev/null 2>&1 || adduser -D -s /bin/sh -G wheel user
for g in video audio input plugdev netdev feedbackd; do addgroup user $g 2>/dev/null || true; done
'
echo "== sbin: $(ls -ld $R/sbin)"; echo "== init: $(ls -l $R/sbin/init)"
du -sh $R
