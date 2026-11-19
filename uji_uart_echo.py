#!/usr/bin/env python3
"""Uji uart_echo.c (U3) secara otomatis dari komputer host.

Skrip mengirim data uji ke board, membaca hasil echo, lalu membandingkannya
byte per byte. Setelah itu skrip mengirim '?' dan membaca statistik
overrun (ovr) dan framing error (ferr) yang dihitung firmware sejak boot.

Data uji memuat semua nilai byte 0x00 sampai 0xFF kecuali '?' (0x3F),
karena '?' adalah perintah statistik dan tidak di-echo.

Perbandingan memakai penyelarasan maju, sehingga byte yang hilang tidak membuat
seluruh byte sesudahnya terhitung berbeda. Byte yang diterima
juga disimpan mentah ke <log>.bin.

Opsi --stopbit 2 membuat host mengirim 11 bit per byte (sekitar 91 persen
laju saluran). Firmware tetap mengirim echo dengan 10 bit per byte, sehingga
uji ini memisahkan kegagalan fungsi dari keterbatasan throughput.

Mode kirim:
  burst  : seluruh data dikirim sekaligus tanpa jeda (default). Karena RX
           dan TX berjalan pada baud yang sama, firmware harus membaca setiap
           byte sebelum byte berikutnya selesai diterima.
  satu   : satu byte dikirim, lalu ditunggu echo-nya sebelum byte berikutnya.

Pemakaian:
    python3 uji_uart_echo.py [--port /dev/ttyUSB1] [--baud 115200]
                             [--ulang 16] [--mode burst|satu] [--stopbit 1|2]
                             [--log uart_echo.log]
Upload ulang uart_echo.c sebelum setiap uji (make upload FW=uart_echo), karena
statistik ovr dan ferr dihitung sejak boot dan tampil maksimum 9.
"""
import argparse
import sys
import time

import serial


def baca_sampai(ser, n, batas_detik):
    """Baca n byte atau sampai batas waktu habis."""
    buf = bytearray()
    akhir = time.monotonic() + batas_detik
    while len(buf) < n and time.monotonic() < akhir:
        buf += ser.read(n - len(buf))
    return bytes(buf)


def selaraskan(kirim, terima, jangkau=16, konfirmasi=4):
    """Hitung byte hilang, berubah nilai, dan sisipan dengan penyelarasan maju.

    Byte yang tidak cocok dicari pasangannya pada `jangkau` byte kiriman
    berikutnya. Pasangan diterima jika `konfirmasi` byte sesudahnya juga cocok,
    supaya pola yang berulang tidak menghasilkan pasangan palsu.
    """
    def cocok(i, j, k=konfirmasi):
        n = min(k, len(kirim) - i, len(terima) - j)
        return kirim[i:i + n] == terima[j:j + n]

    i = j = hilang = ganti = sisip = 0
    contoh = []
    while i < len(kirim) and j < len(terima):
        if kirim[i] == terima[j]:
            i += 1; j += 1
            continue
        lompat = next((d for d in range(1, jangkau + 1) if i + d < len(kirim) and cocok(i + d, j)), None)
        if lompat is not None:
            hilang += lompat
            catat = f"  hilang {lompat} byte di posisi kirim {i}: {kirim[i:i + lompat].hex()}"
            i += lompat
        elif j + 1 < len(terima) and cocok(i, j + 1):
            sisip += 1
            catat = f"  sisipan di posisi terima {j}: {terima[j]:02x}"
            j += 1
        elif (d := next((d for d in range(1, jangkau + 1)
                         if i + d < len(kirim) and cocok(i + d, j, 1)), None)) is not None:
            # dua byte hilang berdekatan: konfirmasi panjang gagal, cukup satu byte cocok
            hilang += d
            catat = f"  hilang {d} byte di posisi kirim {i}: {kirim[i:i + d].hex()}"
            i += d
        else:
            ganti += 1
            catat = f"  berubah di posisi kirim {i}: kirim {kirim[i]:02x}, terima {terima[j]:02x}"
            i += 1; j += 1
        if len(contoh) < 10:
            contoh.append(catat)
    hilang += len(kirim) - i                       # ekor yang tidak pernah kembali
    sisip += len(terima) - j
    return hilang, ganti, sisip, contoh


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--port", default="/dev/ttyUSB1")
    ap.add_argument("--baud", type=int, default=115200)
    ap.add_argument("--ulang", type=int, default=16, help="jumlah pengulangan pola 255 byte")
    ap.add_argument("--mode", choices=["burst", "satu"], default="burst")
    ap.add_argument("--stopbit", type=int, choices=[1, 2], default=1)
    ap.add_argument("--log", default="uart_echo.log")
    a = ap.parse_args()

    pola = bytes(b for b in range(256) if b != ord("?"))
    data = pola * a.ulang
    detik_per_byte = (9 + a.stopbit) / a.baud           # start + 8 data + stop

    stop = serial.STOPBITS_TWO if a.stopbit == 2 else serial.STOPBITS_ONE
    ser = serial.serial_for_url(a.port, baudrate=a.baud, stopbits=stop, timeout=0.2)
    time.sleep(0.3)
    ser.reset_input_buffer()                            # buang banner atau sisa data

    t0 = time.monotonic()
    if a.mode == "burst":
        ser.write(data)
        balik = baca_sampai(ser, len(data), len(data) * detik_per_byte * 2 + 2)
    else:
        balik = bytearray()
        for b in data:
            ser.write(bytes([b]))
            balik += baca_sampai(ser, 1, 0.5)
        balik = bytes(balik)
    lama = time.monotonic() - t0

    hilang, ganti, sisip, contoh = selaraskan(data, balik)
    with open(a.log + ".bin", "wb") as f:
        f.write(balik)

    time.sleep(0.2)
    ser.reset_input_buffer()
    ser.write(b"?")
    stat = baca_sampai(ser, 64, 1.0).decode("ascii", errors="replace").strip()
    ser.close()

    lulus = hilang == 0 and ganti == 0 and sisip == 0 and stat.startswith("ovr=0 ferr=0")
    laporan = [
        f"Port              : {a.port} @ {a.baud} 8N1",
        f"Mode              : {a.mode}, host {9 + a.stopbit} bit per byte (stop bit {a.stopbit})",
        f"Byte dikirim      : {len(data)} ({a.ulang} x pola 255 byte, 0x00-0xFF tanpa 0x3F)",
        f"Byte diterima     : {len(balik)}",
        f"Byte hilang       : {hilang}",
        f"Byte berubah nilai: {ganti}",
        f"Byte sisipan      : {sisip}",
        f"Lama              : {lama:.2f} s (teoretis {len(data) * detik_per_byte:.2f} s)",
        f"Statistik '?'     : {stat or '(tidak ada respons)'}",
    ]
    laporan += contoh
    laporan.append("LULUS" if lulus else "GAGAL")

    teks = "\n".join(laporan)
    print(teks)
    with open(a.log, "w") as f:
        f.write(time.strftime("%Y-%m-%d %H:%M:%S") + "\n" + teks + "\n")
    print(f"(laporan disimpan ke {a.log})")
    sys.exit(0 if lulus else 1)


if __name__ == "__main__":
    main()
