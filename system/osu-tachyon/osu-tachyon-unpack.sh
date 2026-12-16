#!/usr/bin/env bash
set -euo pipefail
umask 022

APPIMAGE=/opt/osu-lazer/osu.AppImage
DEST=/opt/osu-tachyon
LAUNCHER=/usr/bin/osu-lazer

if [[ $EUID -ne 0 ]]; then
    echo "osu-tachyon-unpack: must be run as root" >&2
    exit 1
fi

if [[ ! -x "$APPIMAGE" ]]; then
    echo "osu-tachyon-unpack: $APPIMAGE not found or not executable" >&2
    exit 1
fi

tmp=""
launcher_tmp=""

cleanup() {
    local rc=$?
    trap - EXIT
    if (( rc != 0 )) && [[ -n "$tmp" ]]; then
        if [[ -e "$tmp/previous" || -L "$tmp/previous" ]]; then
            rm -rf -- "$DEST"
            mv -- "$tmp/previous" "$DEST" || true
        fi
    fi
    if [[ -n "$launcher_tmp" ]]; then
        rm -f -- "$launcher_tmp" || true
    fi
    if [[ -n "$tmp" ]]; then
        rm -rf -- "$tmp" || true
    fi
    exit "$rc"
}
trap cleanup EXIT

tmp=$(mktemp -d /opt/.osu-tachyon-unpack.XXXXXX)
(
    cd "$tmp"
    "$APPIMAGE" --appimage-extract >/dev/null
)

if [[ ! -x "$tmp/squashfs-root/AppRun" || ! -x "$tmp/squashfs-root/usr/bin/osu!" ]]; then
    echo "osu-tachyon-unpack: extraction did not produce the expected files" >&2
    exit 1
fi

chown -R root:root "$tmp/squashfs-root"
chmod -R go-w "$tmp/squashfs-root"

if [[ -e "$DEST" || -L "$DEST" ]]; then
    mv -- "$DEST" "$tmp/previous"
fi
mv -- "$tmp/squashfs-root" "$DEST"

launcher_tmp=$(mktemp "$(dirname -- "$LAUNCHER")/.osu-lazer.XXXXXX")
cat >"$launcher_tmp" <<'EOF'
#!/bin/sh
exec env APPIMAGELAUNCHER_DISABLE=1 OSU_EXTERNAL_UPDATE_PROVIDER=1 OSU_EXTERNAL_UPDATE_STREAM=tachyon /opt/osu-tachyon/AppRun "$@"
EOF
chmod 755 "$launcher_tmp"
mv -f -- "$launcher_tmp" "$LAUNCHER"
launcher_tmp=""

echo "osu-tachyon-unpack: unpacked osu!lazer Tachyon to $DEST"
