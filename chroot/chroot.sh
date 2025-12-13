#!/system/bin/sh
# ======================================================
# Minimal chroot script for Android adb shell
# Target: /data/adb/ubuntu
# ======================================================

UBUNTU=/data/adb/ubuntu
echo "[*] Using rootfs: $UBUNTU"

# 1. Sanity check
[ -x "$UBUNTU/bin/bash" ] || {
  echo "[!] ERROR: $UBUNTU/bin/bash not found"
  exit 1
}

# 2. Required dirs
for d in dev proc sys dev/pts dev/shm mnt/android; do
  mkdir -p "$UBUNTU/$d"
done
chmod 1777 "$UBUNTU/dev/shm"

# 3. Mount helpers
mount_bind() {
  mountpoint -q "$2" || mount -o bind "$1" "$2"
}
mount_fs() {
  mountpoint -q "$3" || mount -t "$1" "$2" "$3"
}

# 4. Mount filesystems
mount_bind /dev "$UBUNTU/dev"
mount_fs proc none "$UBUNTU/proc"
mount_fs sysfs none "$UBUNTU/sys"
mount_fs devpts devpts "$UBUNTU/dev/pts"
mount_fs tmpfs tmpfs "$UBUNTU/dev/shm"

# Android storage
[ -d /storage/emulated/0 ] && \
  mount_bind /storage/emulated/0 "$UBUNTU/mnt/android"

# 5. Enter chroot + start sshd
echo "[*] Entering chroot..."

exec chroot "$UBUNTU" /usr/bin/env -i \
  HOME=/root \
  USER=root \
  LOGNAME=root \
  PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin \
  TERM=xterm-256color \
  /bin/sh -c '
    mkdir -p /run/sshd
    chmod 755 /run/sshd
    pgrep -x sshd >/dev/null || /usr/sbin/sshd
    exec /bin/bash --login
  '