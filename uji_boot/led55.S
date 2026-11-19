/* led55.S -- uji minimal BRAM INIT: tanpa crt0, tanpa stack, tanpa lw.
 * LED bank 1 (byte 0x30000 + i*4), nilai pin = bit0, bit1 = arah keluar.
 * Hasil yang diharapkan: LED = 01010101 (7-seg "55"), LD15 mati. */
    .section .text.init
    .globl _start
_start:
    lui  t0, 0x30          # t0 = 0x30000
    li   t1, 3             # pin = 1
    li   t2, 2             # pin = 0
    sw   t1, 0(t0)
    sw   t2, 4(t0)
    sw   t1, 8(t0)
    sw   t2, 12(t0)
    sw   t1, 16(t0)
    sw   t2, 20(t0)
    sw   t1, 24(t0)
    sw   t2, 28(t0)
hang:
    j    hang
