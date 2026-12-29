#!/usr/bin/env bash
# Only for the disposable archiso VM created by tests/kvm.sh arch-auto.
set -euo pipefail
work=/dev/disk/by-id/virtio-npc-work
cache=/dev/disk/by-id/virtio-npc-cache
blank=/dev/disk/by-id/virtio-npc-new-cache
if [[ -b $blank ]]; then cache=$blank; fi
[[ $EUID == 0 && -d /run/archiso && -b $work && -b $cache ]]
[[ $(systemd-detect-virt --vm) == kvm ]]
exec >/dev/ttyS0 2>&1
trap 'echo "Falha na linha $LINENO."' ERR

systemctl start systemd-networkd systemd-resolved pacman-init.service
# shellcheck disable=SC2016 # pacman expands $repo and $arch.
printf 'Server = https://%s.mirror.pkgbuild.com/$repo/os/$arch\n' fastly geo >/etc/pacman.d/mirrorlist
mkfs.ext4 -q "$work"
mount "$work" /srv
if [[ $cache == "$blank" ]]; then
    mkfs.ext4 -q -L NPC_CACHE "$cache"
fi
[[ $(blkid -s LABEL -o value "$cache") == NPC_CACHE ]]
mount "$cache" /var/cache/pacman/pkg
mkdir /srv/{build,desktop,db}
for root in /srv/{build,desktop}; do
    mount --bind "$root" "$root"
done
# An empty database prevents live ISO packages from satisfying dependencies.
common=(base python noctalia)
build=(base-devel lua)
desktop=(diffutils sway swaybg grim tesseract tesseract-data-eng ttf-dejavu mesa)
download() {
    LC_ALL=C pacman --dbpath /srv/db -Syw --noconfirm "${common[@]}" "${build[@]}" "${desktop[@]}"
}
if ! download 2>&1 | tee /srv/download.log; then
    grep -q 'failed retrieving file' /srv/download.log || exit 1
    sleep 5
    download 2>&1 | cat
fi
# Both chroots use the same database snapshot and the guest's package cache.
echo 'Server = file:///srv/db/sync' >/etc/pacman.d/mirrorlist
unshare --net pacstrap -cK /srv/build "${common[@]}" "${build[@]}" 2>&1 | cat
arch-chroot /srv/build useradd -m builder
cp -r /mnt/. /srv/build/home/builder/project
arch-chroot /srv/build chown -R builder:builder /home/builder/project
unshare --net arch-chroot /srv/build runuser -u builder -- bash -ec 'cd ~/project && chmod -R u+w . && makepkg'
echo NPC_MAKEPKG_PASS

unshare --net pacstrap -cK /srv/desktop "${common[@]}" "${desktop[@]}" 2>&1 | cat
cp /srv/build/home/builder/project/noctalia-parental-controls-*.pkg.tar.zst /srv/desktop/package.pkg.tar.zst
arch-chroot /srv/desktop pacman -U --noconfirm /package.pkg.tar.zst
arch-chroot /srv/desktop pacman -Q noctalia-parental-controls noctalia python sway tesseract
arch-chroot /srv/desktop useradd -m -u 1000 alice
arch-chroot /srv/desktop install -Dm644 /usr/share/doc/noctalia-parental-controls/examples/1000.json \
    /etc/noctalia-parental-controls/1000.json
cp -r /mnt/. /srv/desktop/home/alice/project
arch-chroot /srv/desktop chown -R alice:alice /home/alice/project
unshare --net arch-chroot /srv/desktop runuser -u alice -- bash -e <<'SESSION'
cd ~/project
chmod -R u+w .
XDG_RUNTIME_DIR=$(mktemp -d)
export XDG_RUNTIME_DIR
export WLR_BACKENDS=headless WLR_RENDERER=pixman LIBGL_ALWAYS_SOFTWARE=1
cat >check.sh <<'CHECK'
trap 'swaymsg -q exit' EXIT
bash tests/arch-session.sh && touch success
CHECK
printf '%s\n' 'xwayland disable' 'exec bash check.sh' >sway.conf
timeout 360 dbus-run-session -- sway -c "$PWD/sway.conf"
test -f success
SESSION
echo NPC_ARCH_PASS
