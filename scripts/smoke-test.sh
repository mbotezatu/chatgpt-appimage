#!/bin/sh
# Runs inside a throwaway container: extracts the x86_64 AppImage and checks
# that the app survives startup under Xvfb (catches missing runtime libraries
# and broken launcher scripts).
set -eu

if [ "$#" -ne 1 ]; then
    printf 'usage: %s path/to/ChatGPT.AppImage\n' "$0" >&2
    exit 1
fi

work=$(mktemp -d)
cp "$1" "$work/app.AppImage"
chmod 0755 "$work/app.AppImage"
cd "$work"
./app.AppImage --appimage-extract >/dev/null

# Containers lack the user namespaces Chromium's sandbox needs.
rc=0
timeout 20 xvfb-run -a \
    ./squashfs-root/AppRun --no-sandbox --disable-gpu \
    >"$work/out.log" 2>&1 || rc=$?

# 124 means timeout(1) had to kill a still-running app, which is the pass case.
if [ "$rc" -ne 124 ]; then
    printf 'app exited early with status %s\n' "$rc" >&2
    tail -n 50 "$work/out.log" >&2
    exit 1
fi

printf 'smoke test passed\n'
