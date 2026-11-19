# Uji latch axi4_interconnect.v: upstream (latch) vs modifikasi (flip-flop)

Folder: `/home/adhitiya/template_thesis_latex_dteti/uji_latch_20261113_152049`  
Seed: 15; bitstream dari seed 15.

Diff varian latch terhadap repo:

```diff
186c186
< 			always @(posedge CLK) begin
---
> 			always @(m_axi_awvalid[unpk_idx] or RST or m_axi_awaddr[((sword)*unpk_idx+(sword-1)):((sword)*unpk_idx)]) begin
193c193
< 			always @(posedge CLK) begin
---
> 			always @(m_axi_arvalid[unpk_idx] or RST or m_axi_araddr[((sword)*unpk_idx+(sword-1)):((sword)*unpk_idx)]) begin
```

## Sintesis Yosys

| | ff | latch |
|---|---|---|
| Sintesis berhasil | ya | ya |
| LUT (LUT1-6 + INV) | 2730 | 2781 |
| FF (FD*) | 1607 | 1557 |
| CARRY4 | 252 | 252 |
| BRAM (RAMB36/18) | 16 | 16 |
| Sel latch (LD*) | 0 | LDCE 68 |
| "Latch inferred" (proc_dlatch) | 0 | 4 |
| Warning Yosys (total) | 15 | 15 |
| Warning Yosys terkait axi4_interconnect | 12 | 12 |

Rincian `ff`:

```
Warning: Yosys has only limited support for tri-state logic at the moment. (rtl/mriscv/mriscv_axi/axi4_interconnect/axi4_interconnect.v:213)
Warning: Yosys has only limited support for tri-state logic at the moment. (rtl/mriscv/mriscv_axi/axi4_interconnect/axi4_interconnect.v:215)
Warning: Yosys has only limited support for tri-state logic at the moment. (rtl/mriscv/mriscv_axi/axi4_interconnect/axi4_interconnect.v:273)
Warning: Yosys has only limited support for tri-state logic at the moment. (rtl/mriscv/mriscv_axi/axi4_interconnect/axi4_interconnect.v:275)
Warning: Yosys has only limited support for tri-state logic at the moment. (rtl/mriscv/mriscv_axi/axi4_interconnect/axi4_interconnect.v:291)
Warning: Yosys has only limited support for tri-state logic at the moment. (rtl/mriscv/mriscv_axi/axi4_interconnect/axi4_interconnect.v:293)
Warning: Yosys has only limited support for tri-state logic at the moment. (rtl/mriscv/mriscv_axi/axi4_interconnect/axi4_interconnect.v:372)
Warning: Yosys has only limited support for tri-state logic at the moment. (rtl/mriscv/mriscv_axi/axi4_interconnect/axi4_interconnect.v:410)
Warning: Yosys has only limited support for tri-state logic at the moment. (rtl/mriscv/mriscv_axi/axi4_interconnect/axi4_interconnect.v:446)
Warning: Yosys has only limited support for tri-state logic at the moment. (rtl/mriscv/mriscv_axi/axi4_interconnect/axi4_interconnect.v:482)
Warning: Replacing memory \m_axi_araddr_g with list of registers. See rtl/mriscv/mriscv_axi/axi4_interconnect/axi4_interconnect.v:195
Warning: Replacing memory \m_axi_awaddr_g with list of registers. See rtl/mriscv/mriscv_axi/axi4_interconnect/axi4_interconnect.v:188
```

Rincian `latch`:

```
Latch inferred: $paramod$f309eee8699d33c7e2911d1979f30db8b1af01e5\axi4_interconnect.\m_axi_araddr_g[0]'
Latch inferred: $paramod$f309eee8699d33c7e2911d1979f30db8b1af01e5\axi4_interconnect.\m_axi_araddr_g[1]'
Latch inferred: $paramod$f309eee8699d33c7e2911d1979f30db8b1af01e5\axi4_interconnect.\m_axi_awaddr_g[0]'
Latch inferred: $paramod$f309eee8699d33c7e2911d1979f30db8b1af01e5\axi4_interconnect.\m_axi_awaddr_g[1]'
Warning: Yosys has only limited support for tri-state logic at the moment. (rtl/mriscv/mriscv_axi/axi4_interconnect/axi4_interconnect.v:213)
Warning: Yosys has only limited support for tri-state logic at the moment. (rtl/mriscv/mriscv_axi/axi4_interconnect/axi4_interconnect.v:215)
Warning: Yosys has only limited support for tri-state logic at the moment. (rtl/mriscv/mriscv_axi/axi4_interconnect/axi4_interconnect.v:273)
Warning: Yosys has only limited support for tri-state logic at the moment. (rtl/mriscv/mriscv_axi/axi4_interconnect/axi4_interconnect.v:275)
Warning: Yosys has only limited support for tri-state logic at the moment. (rtl/mriscv/mriscv_axi/axi4_interconnect/axi4_interconnect.v:291)
Warning: Yosys has only limited support for tri-state logic at the moment. (rtl/mriscv/mriscv_axi/axi4_interconnect/axi4_interconnect.v:293)
Warning: Yosys has only limited support for tri-state logic at the moment. (rtl/mriscv/mriscv_axi/axi4_interconnect/axi4_interconnect.v:372)
Warning: Yosys has only limited support for tri-state logic at the moment. (rtl/mriscv/mriscv_axi/axi4_interconnect/axi4_interconnect.v:410)
Warning: Yosys has only limited support for tri-state logic at the moment. (rtl/mriscv/mriscv_axi/axi4_interconnect/axi4_interconnect.v:446)
Warning: Yosys has only limited support for tri-state logic at the moment. (rtl/mriscv/mriscv_axi/axi4_interconnect/axi4_interconnect.v:482)
Warning: Replacing memory \m_axi_araddr_g with list of registers. See rtl/mriscv/mriscv_axi/axi4_interconnect/axi4_interconnect.v:195
Warning: Replacing memory \m_axi_awaddr_g with list of registers. See rtl/mriscv/mriscv_axi/axi4_interconnect/axi4_interconnect.v:188
```

## Place and route nextpnr-xilinx (--freq 50)

| Seed | ff Fmax (MHz) | latch Fmax (MHz) |
|---|---|---|
| 15 | 69.44 PASS | GAGAL: ERROR: Unable to place cell '$auto$ff.cc:266:slice$80366', no Bels remaining of  |

- `ff` seed 15: SLICE_LUTX 4353, SLICE_FFX 1655, warning nextpnr 0, bitstream ada
- `latch` seed 15: SLICE_LUTX 4403, SLICE_FFX 1605, warning nextpnr 0, bitstream TIDAK ADA

## Catatan baca

- nextpnr-xilinx tidak menganalisis timing jalur yang melewati latch secara lengkap, jadi Fmax
  varian latch tidak dapat dibaca sebagai jaminan timing. Selisih Fmax antarvarian pada satu seed
  juga bercampur dengan variasi placement; bandingkan sebaran beberapa seed (SEEDS="$(seq 1 20)").
- Kesimpulan fungsional tetap dari uji board: flash kedua bitstream dan jalankan firmware uji yang sama.
