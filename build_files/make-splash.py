#!/usr/bin/env python3
"""Pack the boot splash into build_files/splash.cpio.

Dakota's boot image (initramfs) is built upstream and holds the splash. Linux
accepts several archives back to back and lets later files win, so build.sh adds
this small one to the end instead of rebuilding anything.

Run it again after changing the splash artwork, and commit the result.
"""
import pathlib

root = pathlib.Path(__file__).resolve().parent.parent / "system_files"
files = [
    "usr/share/plymouth/themes/bgrt/bgrt.plymouth",
    "usr/share/plymouth/themes/spinner/watermark.png",
]
dirs = sorted({str(p) for f in files for p in pathlib.PurePath(f).parents if str(p) != "."})


def entry(ino, name, mode, data=b"", nlink=1):
    raw = name.encode() + b"\0"
    fields = [ino, mode, 0, 0, nlink, 0, len(data), 0, 0, 0, 0, len(raw), 0]
    out = b"070701" + b"".join(b"%08X" % f for f in fields) + raw
    out += b"\0" * (-len(out) % 4)
    return out + data + b"\0" * (-len(data) % 4)


archive = b""
for i, name in enumerate(dirs + files, 1):
    if name in dirs:
        archive += entry(i, name, 0o040755, nlink=2)
    else:
        archive += entry(i, name, 0o100644, (root / name).read_bytes())
archive += entry(0, "TRAILER!!!", 0)

target = pathlib.Path(__file__).with_name("splash.cpio")
target.write_bytes(archive)
print(f"{target.name}: {len(archive)} bytes")
