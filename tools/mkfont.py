#!/usr/bin/env python3
"""GRUB'ın unicode.pf2 (GNU Unifont) dosyasından 8x16 PSF2 konsol fontu üretir.
Kullanım: mkfont.py unicode.pf2 blurnt.psf"""
import struct, sys

data = open(sys.argv[1], "rb").read()
pos, index = 0, {}
while pos < len(data):
    name, size = data[pos:pos + 4], struct.unpack(">I", data[pos + 4:pos + 8])[0]
    if name == b"DATA":
        break
    if name == b"CHIX":
        for i in range(pos + 8, pos + 8 + size, 9):
            cp, _, off = struct.unpack(">IBI", data[i:i + 9])
            index[cp] = off
    pos += 8 + size

def glyph(cp):
    """Karakteri 16 baytlık 8x16 hücreye yerleştirir."""
    off = index[cp]
    w, h, xoff, yoff, _ = struct.unpack(">HHhhh", data[off:off + 10])
    bits = int.from_bytes(data[off + 10:off + 10 + (w * h + 7) // 8], "big")
    bits >>= (8 - w * h % 8) % 8
    rows, top = [0] * 16, 14 - (h + yoff)
    for y in range(h):
        for x in range(w):
            if bits >> (w * h - 1 - (y * w + x)) & 1 and 0 <= top + y < 16 and 0 <= xoff + x < 8:
                rows[top + y] |= 0x80 >> (xoff + x)
    return bytes(rows)

# Konsol en fazla 512 karakter tutar: ASCII, Latin-1, Türkçe, çizgi/blok, simgeler
wanted = [*range(0x20, 0x7F), *range(0xA0, 0x100), *map(ord, "ĞğİıŞşŒœ•…✓✔●○►▶"),
          *range(0x2500, 0x25A0)]
chars = [c for c in dict.fromkeys(wanted) if c in index][:511]
chars = chars + [0xFFFD] if 0xFFFD in index else chars
# VGA konsolu boş hücreleri 32. konumla çizer: ASCII kendi kod konumunda kalmalı
ascii_chars = [c for c in chars if 0x20 <= c < 0x7F]
others = [c for c in chars if c not in ascii_chars]
chars = others[:32] + ascii_chars + others[32:]
glyphs = [glyph(c) for c in chars]
table = b"".join(chr(c).encode() + b"\xff" for c in chars)
while len(glyphs) < 512:
    glyphs.append(bytes(16)); table += b"\xff"
header = struct.pack("<8I", 0x864AB572, 0, 32, 1, len(glyphs), 16, 16, 8)
open(sys.argv[2], "wb").write(header + b"".join(glyphs) + table)
print(f"{len(chars)} karakter yazıldı")
