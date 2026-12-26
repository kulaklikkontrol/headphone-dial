#!/usr/bin/env python3
"""Writes the .DS_Store that gives the DMG window its size, color and icon positions.

    python3 tools/dmg_layout.py write <folder> <app name>
    python3 tools/dmg_layout.py read <file>      lists the records of any .DS_Store

Finder needs no scripting this way, so the DMG can be built without opening a window.
"""
import plistlib, struct, sys

def text(s): return struct.pack(">I", len(s.encode("utf-16-be")) // 2) + s.encode("utf-16-be")
def blob(b): return b"blob" + struct.pack(">I", len(b)) + b
def plist(d): return blob(plistlib.dumps(d, fmt=plistlib.FMT_BINARY))
def spot(x, y): return blob(struct.pack(">IIIHH", x, y, 0xFFFFFFFF, 0xFFFF, 0))

def write(path, app):
    window = {"WindowBounds": "{{240, 200}, {600, 400}}", "ShowSidebar": False, "ShowToolbar": False,
              "ShowStatusBar": False, "ShowPathbar": False, "ShowTabView": False,
              "ContainerShowSidebar": False, "PreviewPaneVisibility": False, "SidebarWidth": 180}
    icons = {"viewOptionsVersion": 1, "backgroundType": 1, "backgroundColorRed": 0.97, "backgroundColorGreen": 0.94,
             "backgroundColorBlue": 0.89, "gridOffsetX": 0.0, "gridOffsetY": 0.0, "gridSpacing": 100.0,
             "arrangeBy": "none", "showIconPreview": True, "showItemInfo": False, "labelOnBottom": True,
             "textSize": 13.0, "iconSize": 128.0, "scrollPositionX": 0.0, "scrollPositionY": 0.0}
    records = [(".", b"bwsp", plist(window)), (".", b"icvl", b"typeicnv"), (".", b"icvp", plist(icons)),
               (".", b"vSrn", b"long" + struct.pack(">I", 1)),
               ("Applications", b"Iloc", spot(440, 180)), (app, b"Iloc", spot(160, 180))]
    records.sort(key=lambda r: (r[0].lower(), r[1]))
    node = struct.pack(">II", 0, len(records)) + b"".join(text(n) + c + d for n, c, d in records)
    assert len(node) <= 4096
    # Block 0: allocator tables (2 KB at 0x800), 1: B-tree header (32 bytes at 0x20), 2: the only node (4 KB at 0x1000).
    blocks = [0x800 | 11, 0x20 | 5, 0x1000 | 12]
    free = {6: [0x40], 7: [0x80], 8: [0x100], 9: [0x200], 10: [0x400]}
    free.update({n: [1 << n] for n in range(13, 31)})
    root = struct.pack(">II", len(blocks), 0) + b"".join(struct.pack(">I", b) for b in blocks) + bytes(4 * (256 - len(blocks)))
    root += struct.pack(">I", 1) + b"\x04DSDB" + struct.pack(">I", 1)
    for n in range(32):
        at = free.get(n, [])
        root += struct.pack(">I", len(at)) + b"".join(struct.pack(">I", a) for a in at)
    data = bytearray(0x2000)
    data[0:0x20] = b"Bud1" + struct.pack(">III", 0x800, 0x800, 0x800) + bytes(16)
    data[0x20:0x20 + 20] = struct.pack(">IIIII", 2, 0, len(records), 1, 0x1000)
    data[0x800:0x800 + len(root)] = root
    data[0x1000:0x1000 + len(node)] = node
    with open(path + "/.DS_Store", "wb") as f:
        f.write(b"\0\0\0\1" + data)

def read(path):
    raw = open(path, "rb").read()
    assert raw[:8] == b"\0\0\0\1Bud1", "not a .DS_Store"
    d = raw[4:]
    u = lambda o: struct.unpack_from(">I", d, o)[0]
    r = u(4); count = u(r); address = [u(r + 8 + 4 * i) for i in range(count)]
    p = r + 8 + 4 * ((count + 255) // 256 * 256)
    assert u(p) >= 1 and d[p + 4:p + 9] == b"\x04DSDB"
    at = lambda b: address[b] & ~0x1F
    head = at(u(p + 9))
    def walk(b):
        o = at(b); child = u(o); n = u(o + 4); o += 8
        for _ in range(n):
            if child: yield from walk(u(o)); o += 4
            size = 2 * u(o); name = d[o + 4:o + 4 + size].decode("utf-16-be"); o += 4 + size
            code, kind = d[o:o + 4], d[o + 4:o + 8]; o += 8
            if kind == b"blob": length = u(o); value = d[o + 4:o + 4 + length]; o += 4 + length
            elif kind == b"ustr": length = 2 * u(o); value = d[o + 4:o + 4 + length].decode("utf-16-be"); o += 4 + length
            else: length = {b"bool": 1, b"comp": 8, b"dutc": 8}.get(kind, 4); value = d[o:o + length]; o += length
            yield name, code.decode(), value
        if child: yield from walk(child)
    found = list(walk(u(head)))
    assert len(found) == u(head + 8), "record count differs"
    return found

if __name__ == "__main__":
    if sys.argv[1:2] == ["write"] and len(sys.argv) == 4: write(sys.argv[2], sys.argv[3])
    elif sys.argv[1:2] == ["read"] and len(sys.argv) == 3:
        for name, code, value in read(sys.argv[2]):
            if isinstance(value, bytes) and value[:6] == b"bplist": value = plistlib.loads(value)
            print(name, code, value)
    else: sys.exit(__doc__)
