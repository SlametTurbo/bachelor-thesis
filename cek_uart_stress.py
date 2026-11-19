#!/usr/bin/env python3
"""Periksa log UART dari pengujian board (U3 dan U9).

Jenis log dikenali otomatis dari isinya:
  stress : uart_stress.c, baris "#<counter hex 8 digit> The quick brown fox
           jumps over the lazy dog 0123456789", counter harus naik satu.
  hello  : uart_hello.c, setiap baris harus "Hello UART @ mriscv".
  mul    : mul_test.c, ringkasan "MUL TEST: <lulus>/<total> operasi LULUS"
           (hex) harus lulus = total, dan tidak boleh ada baris "FAIL".

Baris pertama dan terakhir boleh terpotong karena perekaman dimulai dan
dihentikan di tengah pengiriman, jadi keduanya tidak dihitung.

Pemakaian:
    python3 cek_uart_stress.py <log> [--durasi 20] [--jenis stress|hello|mul]
"""
import argparse
import re
import sys

POLA_STRESS = re.compile(r"^#([0-9A-F]{8}) The quick brown fox jumps over the lazy dog 0123456789$")
POLA_HELLO = "Hello UART @ mriscv"
POLA_MUL = re.compile(r"^MUL TEST: ([0-9A-F]{8})/([0-9A-F]{8}) operasi LULUS$")


def kenali(utuh):
    if any(POLA_STRESS.match(b) for b in utuh[:20]):
        return "stress"
    if any(b == POLA_HELLO for b in utuh[:20]):
        return "hello"
    if any(POLA_MUL.match(b) or b.startswith("FAIL ") for b in utuh):
        return "mul"
    return None


def cek_stress(utuh):
    rusak, lompat, sebelum, nilai = [], [], None, []
    for i, b in enumerate(utuh, start=2):
        m = POLA_STRESS.match(b)
        if not m:
            rusak.append((i, b))
            sebelum = None                 # counter tidak bisa dibandingkan
            continue
        n = int(m.group(1), 16)
        nilai.append(n)
        if sebelum is not None and n != (sebelum + 1) & 0xFFFFFFFF:
            lompat.append((i, sebelum, n))
        sebelum = n
    print(f"Baris rusak       : {len(rusak)}")
    print(f"Counter terlewat  : {len(lompat)}")
    if nilai:
        print(f"Rentang counter   : {nilai[0]:08X} sampai {nilai[-1]:08X}")
    for i, b in rusak[:10]:
        print(f"  rusak baris {i}: {b!r}")
    for i, x, y in lompat[:10]:
        print(f"  lompat baris {i}: {x:08X} -> {y:08X}")
    return not rusak and not lompat


def cek_hello(utuh):
    rusak = [(i, b) for i, b in enumerate(utuh, start=2) if b != POLA_HELLO]
    print(f"Baris rusak       : {len(rusak)}")
    for i, b in rusak[:10]:
        print(f"  rusak baris {i}: {b!r}")
    return not rusak


def cek_mul(utuh):
    gagal = [b for b in utuh if b.startswith("FAIL ")]
    ringkas = [POLA_MUL.match(b) for b in utuh]
    ringkas = [(int(m.group(1), 16), int(m.group(2), 16)) for m in ringkas if m]
    lain = [b for b in utuh if b and not b.startswith("FAIL ") and not POLA_MUL.match(b)]
    print(f"Ringkasan         : {len(ringkas)} kali")
    for lulus, total in sorted(set(ringkas)):
        print(f"  {lulus}/{total} operasi lulus")
    print(f"Baris FAIL        : {len(gagal)}")
    print(f"Baris tak dikenal : {len(lain)}")
    for b in (gagal + lain)[:10]:
        print(f"  {b!r}")
    return bool(ringkas) and all(l == t for l, t in ringkas) and not gagal and not lain


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("log")
    ap.add_argument("--durasi", type=float, help="lama perekaman dalam detik")
    ap.add_argument("--jenis", choices=["stress", "hello", "mul"], help="paksa jenis log")
    a = ap.parse_args()

    data = open(a.log, "rb").read().decode("ascii", errors="replace")
    baris = data.replace("\r\n", "\n").split("\n")
    if len(baris) < 3:
        sys.exit("Log terlalu pendek")
    utuh = baris[1:-1]                     # buang baris pertama dan terakhir

    jenis = a.jenis or kenali(utuh)
    if jenis is None:
        sys.exit("Jenis log tidak dikenali, pakai --jenis")
    # Nama berkas yang menyebut firmware lain menandakan firmware salah saat perekaman.
    import os
    nama = os.path.basename(a.log).lower()
    harap = next((j for k, j in (("stress", "stress"), ("hello", "hello"), ("mul", "mul")) if k in nama), None)
    if harap and harap != jenis:
        print(f"Berkas            : {a.log}")
        print(f"Isi log berjenis '{jenis}', padahal nama berkas menunjuk '{harap}'.")
        print("Kemungkinan firmware yang berjalan di board bukan firmware yang dimaksud.")
        print("GAGAL")
        sys.exit(1)
    print(f"Berkas            : {a.log}")
    print(f"Jenis             : {jenis}")
    print(f"Baris diperiksa   : {len(utuh)} (baris pertama dan terakhir diabaikan)")
    if a.durasi:
        print(f"Laju              : {len(utuh) / a.durasi:.1f} baris/detik selama {a.durasi:g} detik")
    ok = {"stress": cek_stress, "hello": cek_hello, "mul": cek_mul}[jenis](utuh)
    print("LULUS" if ok else "GAGAL")
    sys.exit(0 if ok else 1)


if __name__ == "__main__":
    main()
