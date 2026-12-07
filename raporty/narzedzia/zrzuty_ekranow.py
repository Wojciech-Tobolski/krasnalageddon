"""Report screenshots: drives the app on a running Android emulator and saves framed screens.

Usage from the repository root (PowerShell):

    $env:ANDROID_SERIAL = 'emulator-5554'
    python raporty/narzedzia/zrzuty_ekranow.py raporty/sprint2/img mobile/build/app/outputs/flutter-apk/app-debug.apk

Installs the APK, clears the app data, switches the status bar to demo mode (09:41, full
battery and signal, no notifications) and walks through the screens by tapping elements
found with `uiautomator dump`: major selection, map, dwarf details, inventory, building and
statistics. Each screen is saved as NN_name.png in a dark phone bezel, 560 px wide. Raw
screenshots stay in a temporary directory, printed at the start.

adb is taken from PATH or the default SDK location, the device from ANDROID_SERIAL (adb
reads it itself). Requires Pillow.
"""

import argparse
import os
import re
import shutil
import subprocess
import tempfile
import time
import xml.etree.ElementTree as ET
from pathlib import Path

from PIL import Image, ImageDraw

PACKAGE = "pl.edu.pwr.krasnale"
ACTIVITY = f"{PACKAGE}/.MainActivity"
FRAME_WIDTH = 560

# Debug builds run in JIT mode and start slowly; map screens also wait for OSM tiles.
START_TIMEOUT = 60
SCREEN_WAIT = 3
MAP_WAIT = 18
STABLE_TIMEOUT = 60

DEMO = "am broadcast -a com.android.systemui.demo -e command"
DEMO_MODE = [
    "settings put global sysui_demo_allowed 1",
    f"{DEMO} enter",
    f"{DEMO} clock -e hhmm 0941",
    f"{DEMO} battery -e level 100 -e plugged false",
    # "fully" marks Wi-Fi as validated (no "!"); Android 16 ignores the mobile "datatype" and shows "3G".
    f"{DEMO} network -e wifi show -e level 4 -e fully true",
    f"{DEMO} network -e mobile hide",
    f"{DEMO} notifications -e visible false",
]


def find_adb():
    sdk = os.environ.get("ANDROID_HOME") or os.path.expandvars(r"%LOCALAPPDATA%\Android\sdk")
    bundled = Path(sdk) / "platform-tools" / ("adb.exe" if os.name == "nt" else "adb")
    return shutil.which("adb") or str(bundled)


ADB = find_adb()


def adb(*args):
    result = subprocess.run([ADB, *args], capture_output=True)
    if result.returncode != 0:
        raise RuntimeError(f"adb {' '.join(args)}: {result.stderr.decode(errors='replace').strip()}")
    return result.stdout


def shell(cmd):
    return adb("shell", cmd).decode(errors="replace").strip()


def ui_nodes():
    # Without the rm, a failed dump would leave the previous screen's XML to be read.
    dump = "rm -f /sdcard/ui.xml; uiautomator dump /sdcard/ui.xml >/dev/null 2>&1; cat /sdcard/ui.xml 2>/dev/null"
    xml = adb("exec-out", dump).decode("utf-8", errors="replace")
    start = xml.find("<hierarchy")
    if start < 0:
        return []
    try:
        return list(ET.fromstring(xml[start:]).iter("node"))
    except ET.ParseError:
        return []


def find(texts, timeout):
    """Waits for a node whose text or content-desc equals (preferred) or contains one of `texts`."""
    deadline = time.time() + timeout
    while True:
        labelled = [(node, node.get(attr, "")) for node in ui_nodes() for attr in ("text", "content-desc")]
        for text in texts:
            matches = [node for node, value in labelled if value == text] or [
                node for node, value in labelled if text in value
            ]
            if matches:
                return matches[0]
        if time.time() > deadline:
            raise RuntimeError(f"none of {texts} found on screen")
        time.sleep(1)


def wait_for(*texts, timeout=30):
    find(texts, timeout)


def tap(text, timeout=30):
    node = find([text], timeout)
    x1, y1, x2, y2 = map(int, re.findall(r"\d+", node.get("bounds")))
    shell(f"input tap {(x1 + x2) // 2} {(y1 + y2) // 2}")
    print(f"  tap {text!r} -> {node.get('text') or node.get('content-desc')!r}")


def screenshot(raw_dir, name, wait):
    """Sleeps `wait` seconds, then waits until two consecutive frames are identical (tiles loaded)."""
    time.sleep(wait)
    previous, deadline = None, time.time() + STABLE_TIMEOUT
    while True:
        image = adb("exec-out", "screencap -p")
        if image == previous:
            break
        if time.time() > deadline:
            print(f"  warning: {name} still changing after {STABLE_TIMEOUT} s")
            break
        previous = image
        time.sleep(1.5)
    path = raw_dir / f"{name}.png"
    path.write_bytes(image)
    print(f"  screenshot {name}")
    return path


def frame_phone(raw_path, target):
    screen = Image.open(raw_path).convert("RGB")
    w, h = screen.size
    pad, outer, inner = round(w * 8 / 360), round(w * 34 / 360), round(w * 26 / 360)
    framed = Image.new("RGBA", (w + 2 * pad, h + 2 * pad), (0, 0, 0, 0))
    ImageDraw.Draw(framed).rounded_rectangle(
        [0, 0, framed.width - 1, framed.height - 1], outer, fill=(27, 27, 27, 255)
    )
    mask = Image.new("L", (w, h), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, w - 1, h - 1], inner, fill=255)
    framed.paste(screen, (pad, pad), mask)
    framed = framed.resize((FRAME_WIDTH, round(framed.height * FRAME_WIDTH / framed.width)), Image.LANCZOS)
    framed.save(target, optimize=True)
    print(f"  framed {target.name}: {target.stat().st_size // 1024} KB")


def walk_through(raw_dir):
    shots = {}
    shell(f"am start -W -n {ACTIVITY}")
    wait_for("Wybierz swój kierunek", timeout=START_TIMEOUT)
    tap("Informatyka stosowana")
    shots["01_kierunek"] = screenshot(raw_dir, "01_kierunek", SCREEN_WAIT)
    tap("Dołącz do gry")
    wait_for("Pokaż moją pozycję")
    shots["02_mapa"] = screenshot(raw_dir, "02_mapa", MAP_WAIT)
    tap("Wykształciuch")
    wait_for("Zasięg zbierania")
    shots["03_krasnal"] = screenshot(raw_dir, "03_krasnal", SCREEN_WAIT)
    shell("input keyevent 4")
    wait_for("Pokaż moją pozycję")
    time.sleep(1.5)
    tap("Inwentarz")
    wait_for("Zebrane")
    shots["04_inwentarz"] = screenshot(raw_dir, "04_inwentarz", SCREEN_WAIT)
    tap("BEAnka")
    wait_for("Kontroluje", "Budynek wolny", "Krasnale w budynku")
    shots["05_budynek"] = screenshot(raw_dir, "05_budynek", MAP_WAIT)
    tap("Statystyki")
    wait_for("Statystyki terytorium")
    shots["06_statystyki"] = screenshot(raw_dir, "06_statystyki", SCREEN_WAIT)
    return shots


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("out_dir", type=Path, help="directory for the framed screenshots, e.g. raporty/sprint2/img")
    parser.add_argument("apk", type=Path, help="APK to install, e.g. mobile/build/app/outputs/flutter-apk/app-debug.apk")
    args = parser.parse_args()
    if not args.apk.is_file():
        parser.error(f"APK not found: {args.apk}")
    args.out_dir.mkdir(parents=True, exist_ok=True)
    raw_dir = Path(tempfile.mkdtemp(prefix="krasnale_zrzuty_"))

    serial = adb("get-serialno").decode().strip()
    model, release = shell("getprop ro.product.model"), shell("getprop ro.build.version.release")
    print(f"device {serial} ({model}, Android {release}); raw screenshots in {raw_dir}")
    print("install")
    adb("install", "-r", str(args.apk))
    shell(f"pm clear {PACKAGE}")
    for cmd in DEMO_MODE:
        shell(cmd)
    try:
        shots = walk_through(raw_dir)
    finally:
        shell(f"{DEMO} exit")
    for name, raw in shots.items():
        frame_phone(raw, args.out_dir / f"{name}.png")


if __name__ == "__main__":
    main()
