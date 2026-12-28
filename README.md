# SECDED ECC Memory with TMR Control

Radiation-aware memory design and verification project: a (39,32) SECDED-protected memory, scrubbing controller, and triple-modular-redundant control FSM in SystemVerilog.

## Status
- **Week 1:** Setup, Python golden model, and Hamming/SECDED math — **Complete**
- **Week 2:** (39,32) SECDED RTL, protected memory array, background scrubber, TMR control FSM, and verification plan — **Complete & Verified**

## What this project does
- Encodes 32-bit data into a 39-bit SECDED codeword
- Detects and corrects single-bit errors
- Detects double-bit errors (`double_err = 1`, uncorrectable)
- Does not guarantee detection or correction for three or more flipped bits
- Uses a background scrubbing controller (`S_IDLE → S_SCRUB_RD → S_SCRUB_WB`) to repair single-bit upsets before they accumulate
- Uses triple modular redundancy (`u_fsm_a`, `u_fsm_b`, `u_fsm_c`) with a 2-of-3 majority voter and disagreement flag (`tmr_err`) for the control FSM

## Architecture

```mermaid
flowchart LR
    DIN["Write Data (32-bit)"] --> ENC["secded_encoder<br/>(39,32) Hamming SECDED"]
    ENC -->|"39-bit codeword"| MEM[("Memory Array<br/>(39-bit words)")]

    FSM["ctrl_fsm<br/>Read / Write / Scrub Control"] -->|"addr, we, scrub_en"| MEM
    FSM -->|"scrub trigger"| DEC

    MEM -->|"39-bit codeword"| DEC["secded_decoder<br/>Syndrome, SEC/DED"]
    DEC -->|"corrected 32-bit data"| OUT["Read Data (32-bit)"]
    DEC -->|"sbe / dbe flags"| FLAGS["Error Flags"]
    DEC -->|"scrubbed writeback"| MEM

    subgraph TMR["TMR Control Path"]
        direction TB
        C1["ctrl_fsm #1"]
        C2["ctrl_fsm #2"]
        C3["ctrl_fsm #3"]
        V["tmr_voter<br/>(2-of-3 Majority Vote)"]
        C1 --> V
        C2 --> V
        C3 --> V
    end
```

---

## Repository structure

```text
secded-tmr-space-memory/
├── rtl/
│   ├── ecc_mem_tmr.sv             # Top-level module (ctrl_fsm, tmr_voter, SECDED, memory array)
│   ├── secded_39_32.sv            # Standalone (39,32) SECDED encoder & decoder
│   └── counter.sv                 # Utility counter module
├── tb/
│   ├── tb_ecc_mem_tmr.sv          # Top-level testbench with fault injection & scrubbing
│   ├── tb_secded.sv               # Standalone SECDED testbench
│   └── tb_counter.sv              # Counter smoke testbench
├── docs/
│   ├── hamming_map.md             # Hamming (15,11) and (39,32) bit-mapping notes
│   └── reading_notes.md           # References on Hamming, Hsiao, SECDED & space reliability
├── yosys/
│   ├── basics.md                  # Notes on Yosys synthesis flow & commands
│   ├── synth.ys                   # Yosys synthesis script (-noflatten, Lattice iCE40)
│   ├── yosys_stat_tmr_hardened.log# Hierarchy-preserved synthesis stats & log
│   ├── ecc_mem_tmr.json           # Synthesized netlist (input to nextpnr-ice40)
│   ├── ecc_mem_tmr.asc            # Place-and-route bitstream config (HX8K ct256)
│   └── pnr.log                    # nextpnr-ice40 utilization & timing log (44.41 MHz)
├── secded_ref.py                  # Python golden reference model
├── yosys_stat.log                 # Baseline flattened Yosys synthesis log
└── README.md
```

## Conventions
- **RTL / SystemVerilog:** 0-based bit indexing (e.g., `count[3:0]`, `cw_out[38:0]`)
- **Hamming math / docs:** 1-based bit positions (`1..38` for Hamming bits, `p0` / `p39` for overall parity)

## How to run

### Python reference model
```bash
python model/test_hamming.py
python model/secded_ref.py
```

### Simulator
Verified on EDA Playground using Icarus Verilog 12.0 (`-Wall -g2012`):

**Counter smoke test**
```bash
iverilog -Wall -g2012 rtl/counter.sv tb/tb_counter.sv -o sim/counter.out
vvp sim/counter.out
```

**(39,32) SECDED encoder & decoder**
```bash
iverilog -Wall -g2012 rtl/secded_39_32.sv tb/tb_secded.sv -o sim/secded.out
vvp sim/secded.out
```

**SECDED memory + scrubber + TMR FSM**
```bash
iverilog -Wall -g2012 rtl/secded_39_32.sv rtl/ecc_mem_tmr.sv tb/tb_ecc_mem_tmr.sv -o sim/ecc_mem_tmr.out
vvp sim/ecc_mem_tmr.out
```

## Results

### Week 1 — Python Golden Model (`model/hamming.py` + `model/test_hamming.py`)
| Fault Scenario | Trials | Outcome | Rate |
| :--- | :--- | :--- | :--- |
| No error (0-bit) | 1,000 | `ok` (data intact) | 100.00% |
| Single-bit flips | 200 words × 39 positions = 7,800 trials | `single` (corrected) | 100.00% |
| Random double-bit flips | 10,000 | `double` (detected, not corrected) | 100.00% |
| Random triple-bit flips | 10,000 | 6,928 misclassified as `single` and incorrectly corrected; 3,072 classified as `double` | 69.28% / 30.72% |

### Week 1 — Tool Flow Smoke Test (`counter`)
- **Status:** `SMOKE TEST PASSED` (`$finish` at `446000 ps`)
- **Verified:** Asynchronous reset, counting `0–15`, wraparound, mid-cycle asynchronous reset, and 20-cycle post-reset count (`count == 4`)

```text
VCD info: dumpfile dump.vcd opened for output.
SMOKE TEST PASSED
testbench.sv:110: $finish called at 446000 (1ps)
```
[sim/counter_waveform.png]

### Week 1 — Hamming & SECDED Documentation
- Summarized core SEC/SECDED concepts and hardware trade-offs (Hamming 1950, Hsiao 1970) in `docs/reading_notes.md`
- Worked (15,11) + `p0` SECDED encode and single-bit error correction by hand in `docs/Hamming_15_11_notes_with_workings.pdf`
- Mapped the full (39,32) layout, syndrome decision table, and `0x00000001` worked example in `docs/hamming_map.md` and `docs/Hamming_codes_39_32_notes.pdf`

### Week 2 — (39,32) SECDED RTL & Exhaustive Verification (`rtl/secded_39_32.sv` + `tb/tb_secded.sv`)
- **No-error pass-through:** `data_out == data_in`, `single_err = 0`, `double_err = 0`
- **Single-bit error injection (exhaustive):** 39 / 39 bit positions corrected (`single_err = 1`, `double_err = 0`)
- **Double-bit error injection (exhaustive):** 741 / 741 bit pairs detected (`single_err = 0`, `double_err = 1`)
- **Python cross-check (`model/secded_ref.py`):** 200 random 32-bit words × all 39 single-bit and sample double-bit flips passed
- **Simulation outcome:** `Total failures: 0` (`ALL TESTS PASSED`, `0s–782s` run in Icarus Verilog 12.0)

[sim/secded_waveform.png]

### Week 2 — SECDED Memory, Scrubber & TMR FSM (`rtl/ecc_mem_tmr.sv` + `tb/tb_ecc_mem_tmr.sv`)
| Test Case | Stimulus | Verified Outcome |
| :--- | :--- | :--- |
| Normal Write / Read | Write & read `32'hDEAD_BEEF` at `addr 2` | `rdata == 32'hDEAD_BEEF`, `rvalid = 1`, `single_err = 0`, `double_err = 0` |
| 1-Bit Upset + Scrubber | Flip bit 17 in `mem[4]`, enable `scrub_en` | `scrub_fix` pulses; follow-up read returns `32'hCAFE_1234` with `single_err = 0` |
| 2-Bit Upset Detection | Flip bits 3 & 22 in `mem[9]` | Host read asserts `double_err = 1`, `single_err = 0` |
| TMR FSM Fault Injection | `force dut.u_fsm_a.state = 2'd1`, then `release` | `tmr_err = 1` during fault, clears on release; follow-up write/read at `addr 7` passes |

```text
VCD info: dumpfile ecc_mem_tmr.vcd opened for output.
ECC_MEM_TMR Self-Check Complete | Total failures: 0
ALL TESTS PASSED
testbench.sv:233: $finish called at 820000 (1ps)
```
[sim/ecc_mem_tmr_waveform.png]

## Synthesis & Place-and-Route (Yosys + nextpnr-ice40)

Synthesized `ecc_mem_tmr` using **Yosys 0.72+120** and placed & routed for **Lattice iCE40 HX8K (`ct256`)** using **`nextpnr-ice40`**:

| Configuration | `SB_LUT4` | `SB_DFFER` | `SB_DFFR` | `SB_CARRY` | Notes |
|---|---:|---:|---:|---:|---|
| Flattened (`synth_ice40`) | 809 | 707 | 2 | 15 | `opt_merge` removed 712 duplicate cells across flattened hierarchy |
| Hierarchy preserved (`-noflatten`) | 1,202 | 707 | 2 | 14 | Prevented cross-module LUT sharing (`3 × ctrl_fsm` preserved as submodules) |

**Place-and-Route Timing (`nextpnr-ice40 --hx8k --package ct256`):**
- **Max clock frequency ($f_{\max}$):** **44.41 MHz** *(PASS at 12.00 MHz target)*
- **Logic cells used:** 1,871 / 7,680 LCs (`ICESTORM_LC`), 0 Block RAMs (`mem` inferred as registers)
- **I/O ports:** 78 / 206 (`SB_IO`) *(requires `ct256` package; exceeded 39-pin `sg48` UP5K limit)*

To reproduce:
```bash
yosys -s yosys/synth.ys
nextpnr-ice40 --hx8k --package ct256 --json yosys/ecc_mem_tmr.json --asc yosys/ecc_mem_tmr.asc
```
---

## Future Scope

- **Synthesis-Safe TMR Hardening:** Add `(* keep *)` / `(* dont_touch *)` attributes on `u_fsm_a`, `u_fsm_b`, and `u_fsm_c` to prevent synthesis optimization (`opt_merge`) from consolidating the triplicated FSM state registers into a single copy, and re-verify the post-synthesis netlist.
- **Triplicated Voters:** Replicate `u_voter` into three redundant voters so the voting logic itself is not a single point of failure.
- **Hsiao Odd-Weight-Column Code:** Replace the classical extended Hamming parity tree with a Hsiao $H$-matrix to reduce XOR depth and improve clock speed.
- **Bit-Interleaving for Multi-Bit Upsets:** Physically interleave memory array columns so adjacent cell upsets map to separate ECC words.
- **Error Telemetry & Programmable Scrub Rate:** Add a configurable scrub-interval divider and sticky error counters (`single_err`, `double_err`, `tmr_err`) for health monitoring.
- **Baseline & Timing Benchmarking:** Synthesize an unprotected baseline memory alongside `ecc_mem_tmr` (and run `nextpnr` / Vivado / OpenLane) to quantify exact LUT/FF/area overhead and $f_{\max}$ impact.


## References & Docs
- `docs/reading_notes.md` — Literature notes (Hamming 1950, Hsiao 1970, Dodd & Massengill 2003, Lyons & Vanderkulk 1962, XAPP197, Saleh et al. 1990)
- `docs/verification_plan.md` — Test matrix, pass/fail criteria, and scope
- `docs/week2_summary.md` — Week 2 RTL and verification summary
