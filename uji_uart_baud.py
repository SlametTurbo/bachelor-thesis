#!/usr/bin/env python3
"""Uji uart_baud.c (U3) pada satu nilai baud.

Atur SW1:SW0 lebih dulu (00 = 115200, 01 = 9600, 10 = 230400, 11 = 921600),
lalu jalankan skrip ini dengan --baud yang sama. Skrip melakukan dua hal.

1. Baris status. Selama --durasi detik, baris berkala dari firmware dibaca
   dan dicocokkan dengan format "#<n hex 4> @<baud> div=<BAUDDIV hex 4>".
   Nama baud harus sama dengan --baud, BAUDDIV harus sama dengan
   UART_DIV(baud) = (50 MHz + baud/2) / baud, dan n harus naik satu.

2. Echo. Seluruh nilai byte 0x00 sampai 0xFF kecuali '#' (0x23) dikirim
   satu per satu. Setiap byte ditunggu echo-nya sebelum byte berikutnya
   dikirim, karena firmware tidak membaca RX selama mengirim baris status.
   Baris status dibuang dari aliran data, lalu sisanya dibandingkan dengan
   data yang dikirim. Karakter '#' tidak dikirim supaya awal baris status
   selalu bisa dikenali.

Pemakaian:
    python3 uji_uart_baud.py --baud 9600 [--port /dev/ttyUSB1] [--durasi 3]
                             [--log uart_baud_9600.log]
"""
import argparse
import os
import re
import sys
import time

import serial

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from uji_uart_echo import selaraskan          # noqa: E402

CLK_HZ = 50_000_000
STATUS = re.compile(rb"#([0-9A-F]{4}) @(\d+) div=([0-9A-F]{4})\r\n")
INFO = re.compile(rb"uart_baud siap @\d+$|-> pindah ke \d+$|baud sekarang \d+$")


def buang_status(buf):
    """Buang baris status utuh dan baris status yang belum selesai di ujung."""
    sisa = STATUS.sub(b"", bytes(buf))
    k = sisa.find(b"#")
    return sisa if k < 0 else sisa[:k]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--baud", type=int, required=True, choices=[115200, 9600, 230400, 921600])
    ap.add_argument("--port", default="/dev/ttyUSB1")
    ap.add_argument("--durasi", type=float, default=3.0)
    ap.add_argument("--log")
    a = ap.parse_args()
    log = a.log or f"uart_baud_{a.baud}.log"
    div = (CLK_HZ + a.baud // 2) // a.baud
    byte_s = 10 / a.baud

    ser = serial.serial_for_url(a.port, baudrate=a.baud, timeout=0.05)
    time.sleep(0.2)
    ser.reset_input_buffer()

    # 1. baris status
    mentah = bytearray()
    akhir = time.monotonic() + a.durasi
    while time.monotonic() < akhir:
        mentah += ser.read(4096)
    baris = bytes(mentah).split(b"\r\n")[1:-1]          # buang potongan awal dan akhir
    cocok, salah, n_lalu, lompat, info, contoh_status = 0, [], None, 0, [], None
    for b in baris:
        if b == b"" or INFO.match(b):                  # banner setelah reset atau pindah baud
            info.append(b)
            n_lalu = None
            continue
        m = STATUS.fullmatch(b + b"\r\n")
        if not m or int(m.group(2)) != a.baud or int(m.group(3), 16) != div:
            salah.append(b)
            continue
        cocok += 1
        contoh_status = contoh_status or b.decode()
        n = int(m.group(1), 16)
        if n_lalu is not None and n != (n_lalu + 1) & 0xFFFF:
            lompat += 1
        n_lalu = n
    status_ok = cocok > 0 and not salah and lompat == 0

    # 2. echo satu per satu
    data = bytes(b for b in range(256) if b != ord("#"))
    buf = bytearray()
    batas = 0.1 + 40 * byte_s                            # cukup untuk satu baris status
    t0 = time.monotonic()
    for b in data:
        target = len(buang_status(buf)) + 1
        ser.write(bytes([b]))
        tunggu = time.monotonic() + batas
        while time.monotonic() < tunggu and len(buang_status(buf)) < target:
            buf += ser.read(max(1, ser.in_waiting))
    time.sleep(batas)
    buf += ser.read(4096)
    lama = time.monotonic() - t0
    ser.close()
    balik = buang_status(buf)
    hilang, ganti, sisip, contoh = selaraskan(data, balik)
    echo_ok = hilang == ganti == sisip == 0

    laporan = [
        f"Port              : {a.port} @ {a.baud} 8N1",
        f"BAUDDIV harapan   : {div} (0x{div:04X}), baud aktual {CLK_HZ / div:.0f}"
        f" ({(CLK_HZ / div / a.baud - 1) * 100:+.2f}%)",
        f"Baris status      : {cocok} cocok, {len(salah)} tidak cocok, {lompat} counter terlewat"
        f" dalam {a.durasi:g} s",
    ]
    if contoh_status:
        laporan.append(f"  contoh          : {contoh_status}")
    laporan += [f"  tidak cocok     : {b!r}" for b in salah[:5]]
    laporan += [f"  info (diabaikan): {b.decode(errors='replace')}" for b in info if b][:5]
    laporan += [
        f"Echo dikirim      : {len(data)} byte (0x00-0xFF tanpa 0x23), satu per satu",
        f"Echo diterima     : {len(balik)} byte setelah baris status dibuang",
        f"Hilang/berubah/sisipan : {hilang}/{ganti}/{sisip}",
        f"Lama echo         : {lama:.2f} s",
    ]
    laporan += contoh
    laporan.append("LULUS" if status_ok and echo_ok else "GAGAL")
    teks = "\n".join(laporan)
    print(teks)
    with open(log, "w") as f:
        f.write(time.strftime("%Y-%m-%d %H:%M:%S") + "\n" + teks + "\n")
    with open(log + ".bin", "wb") as f:
        f.write(bytes(mentah) + b"\n---- echo ----\n" + bytes(buf))
    print(f"(laporan disimpan ke {log})")
    sys.exit(0 if status_ok and echo_ok else 1)


if __name__ == "__main__":
    main()
