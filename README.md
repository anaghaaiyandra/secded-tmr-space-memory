# SECDED ECC Memory with TMR Control

Radiation-aware memory design and verification project: a (39,32) SECDED-protected memory, scrubbing controller, and triple-modular-redundant control FSM in SystemVerilog.

## Status
- **Week 1:** Setup and Hamming fundamentals — **Complete**
- **Week 2:** (39,32) SECDED encoder/decoder RTL & exhaustive verification — **Complete** *(Memory wrapper, scrubbing controller, and TMR FSM in progress)*

## What this project does
- Encodes 32-bit data into a 39-bit SECDED codeword
- Detects and corrects single-bit errors
- Detects double-bit errors (`double_err = 1`, uncorrectable)
- Does not guarantee detection or correction for three or more flipped bits
- Uses a scrubber to prevent single-bit errors from accumulating *(in progress)*
- Uses triple modular redundancy for the control FSM *(in progress)*

## Repository structure
- `rtl/` — SystemVerilog design files (`counter.sv`, `secded_39_32.sv`)
- `tb/` — SystemVerilog testbenches (`tb_counter.sv`, `tb_secded.sv`)
- `model/` — Independent Python reference model and tests (`hamming.py`, `test_hamming.py`, `secded_ref.py`)
- `docs/` — Design notes (`reading_notes.md`, `hamming_map.md`), hand calculations (`Hamming_15_11_notes_with_workings.pdf`, `Hamming_codes_39_32_notes.pdf`), verification plan, reports
- `sim/` — Simulation scripts and waveform evidence (`counter_waveform.png`, `secded_waveform.png`)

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
- Summarized core SEC/SECDED concepts and hardware trade-offs (Hamming 1950, Hsiao 1970, MIT 18.200) in `docs/reading_notes.md`
- Worked (15,11) + `p0` SECDED encode and single-bit error correction by hand in `docs/Hamming_15_11_notes_with_workings.pdf`
- Mapped the full (39,32) layout, syndrome decision table, and `0x00000001` worked example in `docs/hamming_map.md` and `docs/Hamming_codes_39_32_notes.pdf`

### Week 2 — (39,32) SECDED RTL & Exhaustive Verification (`rtl/secded_39_32.sv` + `tb/tb_secded.sv`)
- **No-error pass-through:** `data_out == data_in`, `single_err = 0`, `double_err = 0`
- **Single-bit error injection (exhaustive):** 39 / 39 bit positions corrected (`single_err = 1`, `double_err = 0`)
- **Double-bit error injection (exhaustive):** 741 / 741 bit pairs detected (`single_err = 0`, `double_err = 1`)
- **Python cross-check (`model/secded_ref.py`):** 200 random 32-bit words × all 39 single-bit and sample double-bit flips passed
- **Simulation outcome:** `Total failures: 0` (`ALL TESTS PASSED`, `0s–782s` run in Icarus Verilog 12.0)

[sim/secded_waveform.png]

## References
- `docs/reading_notes.md`
