#!/usr/bin/env bash
# Chạy APK đã ký trên máy ảo Android 12, kiểm tra màu và phản hồi nút Hà Nội.
set -euo pipefail
pkg="$1"
apk="$2"
adb wait-for-device
adb shell wm size 640x1280
adb shell wm size
adb shell input keyevent KEYCODE_WAKEUP
adb shell wm dismiss-keyguard
adb install -r "$apk"
adb logcat -c
activity="$(adb shell cmd package resolve-activity --brief "$pkg" | tail -1 | tr -d '\r')"
echo "Starting $activity"
adb shell am start -W -n "$activity"
trap 'adb logcat -d | grep -Ei "godot|PHOHO|fatal exception|fatal signal|AndroidRuntime" | tail -100 || true' EXIT
for i in {1..78}; do
    sleep 2
    adb shell pidof "$pkg" >/dev/null
    adb logcat -d -s godot > /tmp/start.log
    if grep -q 'PHOHO_PLAYABLE' /tmp/start.log; then break; fi
done
sleep 2
adb exec-out screencap -p > "$pkg.png"
grep -m1 'PHOHO_PLAYABLE' /tmp/start.log
if [[ $pkg == *.vk ]]; then grep -m1 'PHOHO_PLAYABLE mobile' /tmp/start.log; fi
# Test touch-only aim and a tap shorter than the cooldown. The marker comes
# from the shot counter after gun.tick, never from the input handler.
wait_game_log() {
    for n in {1..28}; do
        adb logcat -d -s godot > /tmp/input.log
        if grep -F "$1" /tmp/input.log; then return 0; fi
        sleep 1
    done
    tail -40 /tmp/input.log
    return 1
}
adb shell input touchscreen tap 1022 531
wait_game_log 'PHOHO_AIM true'
adb shell input touchscreen tap 1181 534
wait_game_log 'PHOHO_FIRE 1'
sleep 3
adb exec-out screencap -p > "$pkg-fire.png"
adb shell input touchscreen tap 1022 531
wait_game_log 'PHOHO_AIM false'
# Đợi máy ảo vẽ xong sau khi chạm. Một khung hình phần mềm có thể tốn vài giây.
adb shell input touchscreen swipe 103 55 103 55 180
for i in {1..20}; do
    sleep 1
    adb logcat -d -s godot > /tmp/menu.log
    if grep -q 'PHOHO_MENU true' /tmp/menu.log; then break; fi
done
grep 'PHOHO_MENU true' /tmp/menu.log
sleep 6
adb exec-out screencap -p > "$pkg-menu.png"
adb shell pidof "$pkg"
python3 - "$pkg" <<'PY'
from PIL import Image,ImageChops,ImageStat
import sys
scene,menu=[Image.open(sys.argv[1]+s+'.png').convert('RGB') for s in ('','-menu')]
w,h=scene.size
center=scene.crop((w//4,h//5,3*w//4,h*4//5))
detail=ImageStat.Stat(center)
change=sum(ImageStat.Stat(ImageChops.difference(scene,menu)).mean)/3
print('Android',w,h,'RGB',detail.mean,'contrast',detail.stddev,'menu change',change)
r,g,b=detail.mean
assert w>h and min(r,g,b)>18 and r<2.6*g, 'black or red frame'
assert min(detail.stddev)>12 and change>15, 'scene or controls missing'
PY
adb shell am force-stop "$pkg"
echo "ANDROID PASS $pkg"
