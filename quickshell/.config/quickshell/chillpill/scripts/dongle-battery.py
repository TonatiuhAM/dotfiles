#!/usr/bin/env python3
"""Battery of 2.4G devices behind Compx (CX) receivers, read over hidraw.

Compx receivers (VXE/ATK mice, Lofree keyboards, VGN, Redragon...) expose a
vendor channel: report ID 0x08, 16 bytes + checksum, where the whole frame
must sum to 0x55 (mod 256).

  query  08 03 00..00 4a  -> online?   reply[6] = 1 when the device is awake
  query  08 04 00 00 00 FL .. -> battery reply[2] = status (0 ok, 1 = bad request)
                                       reply[6] = percent, reply[7] = charging,
                                       reply[8:10] = millivolts (big endian)

A sleeping device does not answer the battery query, so the last good reading
is cached in ~/.cache/chillpill/dongle-battery.json and reported as "asleep".

Prints one JSON line per poll to stdout (consumed by DongleBattery.qml):
  [{"id", "name", "kind", "percent", "charging", "online", "stale", "updated"}]

Usage: dongle-battery.py [interval_seconds]   (0 = single shot)
"""
import glob
import json
import os
import re
import select
import sys
import time

CACHE = os.path.expanduser("~/.cache/chillpill/dongle-battery.json")

# VID:PID -> (label, kind). The Lofree keyboard receiver spoofs an Apple id.
KNOWN = {
    "05ac:024f": ("Lofree", "keyboard"),
    "373b:1085": ("VXE", "mouse"),
}


def packet(cmd, flag=0x00):
    p = [0x08, cmd, 0, 0, 0, flag] + [0] * 10
    p.append((0x55 - sum(p)) & 0xFF)
    return bytes(p)


def valid(frame):
    return len(frame) >= 17 and frame[0] == 0x08 and sum(frame[:17]) & 0xFF == 0x55


def uevent(path):
    out = {}
    try:
        with open(path) as f:
            for line in f:
                k, _, v = line.strip().partition("=")
                out[k] = v
    except OSError:
        pass
    return out


def has_vendor_channel(node):
    """Report descriptor declares report ID 8 with 16-byte reports."""
    try:
        with open(f"/sys/class/hidraw/{node}/device/report_descriptor", "rb") as f:
            desc = f.read()
    except OSError:
        return False
    i = desc.find(b"\x85\x08")
    return i >= 0 and b"\x95\x10" in desc[i:i + 96]


def find_receivers():
    """One hidraw node per receiver: the interface carrying report 8."""
    found = {}
    for path in sorted(glob.glob("/sys/class/hidraw/hidraw*")):
        node = os.path.basename(path)
        ev = uevent(f"{path}/device/uevent")
        m = re.match(r"0003:0000([0-9A-F]{4}):0000([0-9A-F]{4})", ev.get("HID_ID", ""))
        if not m or not has_vendor_channel(node):
            continue
        vidpid = f"{m.group(1)}:{m.group(2)}".lower()
        receiver = re.sub(r"/input\d+$", "", ev.get("HID_PHYS", node))
        if receiver in found:
            continue
        name, kind = KNOWN.get(vidpid, (ev.get("HID_NAME", node), "device"))
        found[receiver] = {"id": vidpid, "name": name, "kind": kind, "dev": f"/dev/{node}"}
    return list(found.values())


def transact(fd, frame, timeout=0.6):
    """Writes a request and returns the first valid reply echoing its command."""
    os.write(fd, frame)
    end = time.time() + timeout
    while time.time() < end:
        r, _, _ = select.select([fd], [], [], 0.1)
        if not r:
            continue
        d = os.read(fd, 64)
        # receivers also push unrelated 0x08 frames (e.g. cmd 0x08), skip them
        if valid(d) and d[1] == frame[1]:
            return d
    return None


def query(dev):
    """Returns (online, reading|None). reading = dict(percent, charging)."""
    try:
        fd = os.open(dev, os.O_RDWR | os.O_NONBLOCK)
    except OSError:
        return False, None
    online, reading = False, None
    try:
        # drop stale frames
        while select.select([fd], [], [], 0.03)[0]:
            os.read(fd, 64)
        info = transact(fd, packet(0x03))
        if info is None or info[6] != 1:
            return False, None  # asleep / off: it won't answer 0x04
        online = True
        # byte 5 of the 0x03 reply carries the device type; keyboard receivers
        # (bit 7 set, e.g. Lofree) only answer 0x04 when the request repeats
        # the 0x80 flag in that same byte, otherwise they reply status 1
        flag = 0x80 if info[5] & 0x80 else 0x00
        d = transact(fd, packet(0x04, flag))
        if d is not None and d[2] == 0 and 0 <= d[6] <= 100:
            reading = {"percent": d[6], "charging": d[7] == 1}
    except OSError:
        pass
    finally:
        os.close(fd)
    return online, reading


def load_cache():
    try:
        with open(CACHE) as f:
            return json.load(f)
    except (OSError, ValueError):
        return {}


def save_cache(cache):
    try:
        os.makedirs(os.path.dirname(CACHE), exist_ok=True)
        tmp = CACHE + ".tmp"
        with open(tmp, "w") as f:
            json.dump(cache, f)
        os.replace(tmp, CACHE)
    except OSError:
        pass


def poll(cache):
    out = []
    for rx in find_receivers():
        online, reading = query(rx["dev"])
        prev = cache.get(rx["id"], {})
        if reading:
            prev = {"percent": reading["percent"], "charging": reading["charging"],
                    "updated": int(time.time())}
            cache[rx["id"]] = prev
        out.append({
            "id": rx["id"],
            "name": rx["name"],
            "kind": rx["kind"],
            "percent": prev.get("percent"),
            "charging": bool(reading and reading["charging"]),
            "online": online,
            # percent comes from cache (device asleep or on cable)
            "stale": reading is None,
            "updated": prev.get("updated"),
        })
    return out


def main():
    interval = float(sys.argv[1]) if len(sys.argv) > 1 else 0
    cache = load_cache()
    while True:
        before = json.dumps(cache, sort_keys=True)
        print(json.dumps(poll(cache)), flush=True)
        if json.dumps(cache, sort_keys=True) != before:
            save_cache(cache)
        if interval <= 0:
            return
        time.sleep(interval)


if __name__ == "__main__":
    try:
        main()
    except (KeyboardInterrupt, BrokenPipeError):
        pass
