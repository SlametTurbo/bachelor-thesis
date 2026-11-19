#!/usr/bin/env python3
"""Rekam dan analisis log UART oled_i2c_stress.c (U4).

Firmware mengirim satu baris per ronde (hex, nilai counter sejak boot):
    R=0003 DIV=007D F=0045 N=0000 A=0000 S=0000 T=0000 C=0012A4F0
R  : jumlah ronde yang sudah selesai; baris R=k dikirim setelah ronde ke-k
DIV: nilai DIV ronde tersebut (31, 62, 125, 31, ... urutan div_tab)
F  : jumlah frame; N, A, S, T: counter error; C: cycle frame terakhir (rdcycle)

Model timing i2c_master.v (satu phase = DIV cycle, 4 phase per bit SCL):
    START 4 phase, satu byte + ACK 36 phase, STOP 4 phase.
    ssd1306_display() = 6 x cmd (START, 3 byte, STOP) + 1 transaksi data
                        (START, 2 + 1024 byte, STOP) = 1044 byte, 7 START, 7 STOP
                      -> waktu bus ideal 37640 * DIV cycle.
    Satu ronde = 20 frame + 1026 cmd (hammer 512 x 2 + 2) = 23958 byte ber-ACK
                 dan waktu bus ideal 871816 * DIV cycle.

Pemakaian:
    python3 uji_i2c_stress.py rekam --durasi 3600 [--port /dev/ttyUSB1] [--log i2c_stress.log]
    python3 uji_i2c_stress.py analisis i2c_stress.log [--csv per_div.csv]

Pada rekam, setiap baris disimpan bersama waktu host saat baris diterima
("<detik>\\t<baris>"), lalu analisis dijalankan otomatis. Ctrl-C menghentikan
perekaman lebih awal tanpa membuang data.
"""
import argparse
import math
import re
import sys
import time
from collections import defaultdict
from datetime import datetime

CLK_HZ = 50_000_000
FRAME_BYTES = 6 * 3 + 2 + 1024              # 1044
FRAME_PHASES = 7 * 4 + FRAME_BYTES * 36 + 7 * 4   # 37640
FRAMES_PER_ROUND = 2 + 16 + 1 + 1             # A, B, C, D
HAMMER_CMDS = 512 * 2 + 2
CMD_PHASES = 4 + 3 * 36 + 4                   # 116
ROUND_BYTES = FRAMES_PER_ROUND * FRAME_BYTES + HAMMER_CMDS * 3      # 23958
ROUND_PHASES = FRAMES_PER_ROUND * FRAME_PHASES + HAMMER_CMDS * CMD_PHASES  # 871816

POLA = re.compile(r"R=([0-9A-F]{4}) DIV=([0-9A-F]{4}) F=([0-9A-F]{4}) N=([0-9A-F]{4}) "
                  r"A=([0-9A-F]{4}) S=([0-9A-F]{4}) T=([0-9A-F]{4}) C=([0-9A-F]{8})$")


# ---------------------------------------------------------------------------
# Rekam
# ---------------------------------------------------------------------------
def rekam(a):
    import serial
    ser = serial.serial_for_url(a.port, baudrate=115200, timeout=0.5)
    ser.reset_input_buffer()
    t0 = time.time()
    n = 0
    buf = b""
    print(f"Merekam {a.port} selama {a.durasi:.0f} s ke {a.log} (Ctrl-C untuk berhenti) ...")
    with open(a.log, "w") as f:
        f.write(f"# oled_i2c_stress mulai {datetime.now().isoformat(timespec='seconds')}\n")
        try:
            while time.time() - t0 < a.durasi:
                buf += ser.read(256)
                while b"\n" in buf:
                    baris, buf = buf.split(b"\n", 1)
                    t = time.time() - t0
                    s = baris.decode("ascii", "replace").strip()
                    f.write(f"{t:.6f}\t{s}\n")
                    f.flush()
                    n += 1
                    if n % 50 == 0 or n <= 3:
                        print(f"  {t:8.1f} s  {s}")
        except KeyboardInterrupt:
            print("\nDihentikan.")
    print(f"{n} baris direkam ({time.time() - t0:.0f} s).")
    analisis(argparse.Namespace(log=a.log, csv=None))


# ---------------------------------------------------------------------------
# Analisis
# ---------------------------------------------------------------------------
def baca(log):
    rows, rusak = [], []
    for nomor, s in enumerate(open(log, errors="replace"), start=1):
        s = s.rstrip("\n")
        if not s or s.startswith("#"):
            continue
        t, _, isi = s.partition("\t") if "\t" in s else ("nan", "", s)
        m = POLA.search(isi.strip())
        if not m:
            rusak.append((nomor, isi))
            continue
        v = [int(x, 16) for x in m.groups()]
        rows.append(dict(baris=nomor, t=float(t), R=v[0], DIV=v[1], F=v[2], N=v[3],
                         A=v[4], S=v[5], T=v[6], C=v[7]))
    return rows, rusak


def regresi(xs, ys):
    n = len(xs)
    mx, my = sum(xs) / n, sum(ys) / n
    sxx = sum((x - mx) ** 2 for x in xs)
    sxy = sum((x - mx) * (y - my) for x, y in zip(xs, ys))
    b = sxy / sxx
    a = my - b * mx
    ss_res = sum((y - (a + b * x)) ** 2 for x, y in zip(xs, ys))
    ss_tot = sum((y - my) ** 2 for y in ys)
    r2 = 1 - ss_res / ss_tot if ss_tot else 1.0
    return b, a, r2


def statistik(v):
    m = sum(v) / len(v)
    sd = math.sqrt(sum((x - m) ** 2 for x in v) / (len(v) - 1)) if len(v) > 1 else 0.0
    return m, sd, min(v), max(v)


def analisis(a):
    rows, rusak = baca(a.log)
    print(f"\n=== Analisis {a.log} ===")
    print(f"Baris valid {len(rows)}, baris tidak cocok format {len(rusak)} "
          f"(baris terpotong di awal/akhir rekaman wajar)")
    for nomor, isi in rusak[:5]:
        print(f"  baris {nomor}: {isi!r}")
    if not rows:
        return 1

    # Pecah per boot (R turun = board di-reset). Counter error kumulatif sejak boot.
    seg, segs = [rows[0]], []
    lompat = 0
    for p, q in zip(rows, rows[1:]):
        if q["R"] < p["R"]:
            segs.append(seg); seg = [q]; continue
        if q["R"] != p["R"] + 1 or q["F"] != (p["F"] + (q["R"] - p["R"]) * FRAMES_PER_ROUND) & 0xFFFF:
            lompat += 1
        seg.append(q)
    segs.append(seg)

    print(f"Segmen boot {len(segs)}, ronde terlewat/tidak konsisten {lompat}")
    tot_ronde = tot_err = 0
    err = dict(N=0, A=0, S=0, T=0)
    for s in segs:
        akhir = s[-1]
        # F 16 bit dapat overflow; R juga 16 bit (65535 ronde, sekitar 20 jam).
        tot_ronde += akhir["R"]
        for k in err:
            err[k] += akhir[k]
    tot_err = sum(err.values())
    n_byte = tot_ronde * ROUND_BYTES
    print(f"Ronde selesai sejak boot {tot_ronde}, byte ber-ACK {n_byte:,}"
          f" ({tot_ronde * FRAMES_PER_ROUND:,} frame + {tot_ronde * HAMMER_CMDS:,} transaksi pendek)")
    print("Error kumulatif: " + ", ".join(f"{k}={v}" for k, v in err.items()))
    if err["N"] == 0 and err["A"] == 0:
        print(f"Batas atas laju NACK/arbitrasi (95%, rule of three): 3/{n_byte:,} = {3 / n_byte:.2e} per byte")
    else:
        print(f"Laju NACK/arbitrasi teramati: {(err['N']) / n_byte:.2e} per byte")
    if err["S"] == 0 and err["T"] == 0:
        nf = tot_ronde * FRAMES_PER_ROUND
        print(f"Batas atas laju error S/T (95%): 3/{nf:,} = {3 / nf:.2e} per frame")

    # Statistik per DIV dari baris yang terekam.
    per = defaultdict(list)
    for r in rows:
        per[r["DIV"]].append(r)
    dt = defaultdict(list)
    for s in segs:
        for p, q in zip(s, s[1:]):
            if q["R"] == p["R"] + 1 and not math.isnan(q["t"]):
                dt[q["DIV"]].append(q["t"] - p["t"])

    print("\nWaktu satu frame (C, cycle @50 MHz), ideal bus = 37640 x DIV:")
    hdr = (f"{'DIV':>4} {'f_SCL kHz':>9} {'ronde':>6} {'C rata-rata':>12} {'sd':>8} {'min':>10} {'max':>10}"
           f" {'ideal':>10} {'efisiensi':>9} {'ovh/byte':>8} {'byte/s':>8} {'fps':>6} {'t_ronde s':>9} {'bus/ronde':>9}")
    print(hdr)
    csv = ["div,f_scl_hz,ronde,c_mean,c_sd,c_min,c_max,c_ideal,efisiensi,overhead_cycle_per_byte,"
           "byte_per_s,fps,t_ronde_mean_s,t_ronde_sd_s,bus_per_ronde"]
    for d in sorted(per):
        c = [r["C"] for r in per[d]]
        m, sd, lo, hi = statistik(c)
        ideal = FRAME_PHASES * d
        f_scl = CLK_HZ / (4 * d)
        ovh = (m - ideal) / FRAME_BYTES
        bps = FRAME_BYTES * CLK_HZ / m
        fps = CLK_HZ / m
        if dt[d]:
            tr, tsd, _, _ = statistik(dt[d])
            bus = ROUND_PHASES * d / CLK_HZ / tr
            tr_s, bus_s = f"{tr:9.3f}", f"{bus:9.1%}"
        else:
            tr = tsd = bus = float("nan"); tr_s = bus_s = f"{'-':>9}"
        print(f"{d:4d} {f_scl / 1e3:9.1f} {len(c):6d} {m:12.0f} {sd:8.1f} {lo:10d} {hi:10d}"
              f" {ideal:10d} {ideal / m:9.1%} {ovh:8.1f} {bps:8.0f} {fps:6.2f} {tr_s} {bus_s}")
        csv.append(f"{d},{f_scl:.1f},{len(c)},{m:.1f},{sd:.2f},{lo},{hi},{ideal},{ideal / m:.5f},"
                   f"{ovh:.2f},{bps:.1f},{fps:.4f},{tr:.5f},{tsd:.5f},{bus:.5f}")

    if len(per) >= 2:
        xs = [r["DIV"] for r in rows]
        ys = [r["C"] for r in rows]
        b, c0, r2 = regresi(xs, ys)
        print(f"\nRegresi C = a*DIV + b  (n={len(xs)} ronde)")
        print(f"  a = {b:.2f} cycle/DIV  (model 37640, selisih {b / FRAME_PHASES - 1:+.4%})")
        print(f"  b = {c0:.0f} cycle per frame = {c0 / FRAME_BYTES:.1f} cycle per byte "
              f"= {c0 / CLK_HZ * 1e3:.3f} ms (overhead firmware, tidak bergantung DIV)")
        print(f"  R^2 = {r2:.6f}")
        csv.append(f"# regresi,a={b:.4f},b={c0:.2f},r2={r2:.8f},n={len(xs)}")

    if getattr(a, "csv", None):
        open(a.csv, "w").write("\n".join(csv) + "\n")
        print(f"\nCSV per DIV: {a.csv}")
    return 0


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    r = sub.add_parser("rekam")
    r.add_argument("--port", default="/dev/ttyUSB1")
    r.add_argument("--durasi", type=float, default=3600)
    r.add_argument("--log", default=f"i2c_stress_{datetime.now():%Y%m%d_%H%M%S}.log")
    n = sub.add_parser("analisis")
    n.add_argument("log")
    n.add_argument("--csv")
    a = ap.parse_args()
    sys.exit(rekam(a) if a.cmd == "rekam" else analisis(a))


if __name__ == "__main__":
    main()
