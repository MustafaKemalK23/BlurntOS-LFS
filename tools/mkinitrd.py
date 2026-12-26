#!/usr/bin/env python3
"""Root yetkisi (ve fakeroot) gerektirmeden initramfs paketler.
Kullanım: mkinitrd.py <rootfs> <initrd.img>"""
import gzip, os, stat, sys

root, out = sys.argv[1], sys.argv[2]
ino, chunks = 0, []

def add(name, mode, body=b"", rdev=(0, 0)):
    global ino
    ino += 1
    n = name.encode() + b"\0"
    fields = [ino, mode, 0, 0, 1, 0, len(body), 0, 0, *rdev, len(n), 0]
    head = b"070701" + b"".join(b"%08X" % f for f in fields) + n
    chunks.append(head + b"\0" * (-len(head) % 4) + body + b"\0" * (-len(body) % 4))

seen = set()
for base, dirs, files in os.walk(root):
    dirs.sort()
    for entry in dirs + sorted(files):
        path = os.path.join(base, entry)
        name = os.path.relpath(path, root)
        st = os.lstat(path)
        if stat.S_ISLNK(st.st_mode):
            add(name, st.st_mode, os.readlink(path).encode())
        elif stat.S_ISDIR(st.st_mode):
            add(name, st.st_mode); seen.add(name)
        elif stat.S_ISREG(st.st_mode):
            mode = st.st_mode
            if name == "etc/shadow":
                mode = stat.S_IFREG | 0o600
            with open(path, "rb") as f:
                add(name, mode, f.read())

if "dev" not in seen:
    add("dev", stat.S_IFDIR | 0o755)
add("dev/console", stat.S_IFCHR | 0o600, rdev=(5, 1))
add("dev/null", stat.S_IFCHR | 0o666, rdev=(1, 3))
add("TRAILER!!!", 0)
with open(out, "wb") as f:
    f.write(gzip.compress(b"".join(chunks), 9, mtime=0))
