# Verification Plan — `(39,32)` SECDED ECC Memory with TMR Control

## 1. Verification Objectives
Verify functional correctness, fault detection/correction coverage, and single-event upset (SEU) resilience across:
1. **Tool Flow Baseline:** Confirm Icarus Verilog (`-Wall -g2012`) compilation, reset behavior, and VCD waveform capture (`counter.sv`).
2. **Algorithmic Golden Model:** Validate `(39,32)` extended Hamming SECDED math in Python (`model/hamming.py`, `model/secded_ref.py`).
3. **`(39,32)` SECDED Codec (`rtl/secded_39_32.sv`):** Exhaustively verify 0-bit, 1-bit, and 2-bit error handling across all 39 codeword bit positions.
4. **Protected Memory, Scrubber & TMR FSM (`rtl/ecc_mem_tmr.sv`):** Verify normal host read/write transactions, autonomous background scrubbing of 1-bit memory upsets, 2-bit uncorrectable error flagging, and 2-of-3 majority-voted TMR resilience under a forced FSM state fault.

---

## 2. Simulation Environment & Tools
- **HDL Simulator:** Icarus Verilog 12.0 (`-Wall -g2012`) via EDA Playground
- **Waveform Viewer:** EPWave (`.vcd` dump verification)
- **Reference Models:** Python 3 (`model/test_hamming.py`, `model/secded_ref.py`)

---

## 3. Verification Matrix

### A. Tool Flow Smoke Test (`tb/tb_counter.sv`)
| ID | Test Case | Stimulus / Check | Expected Outcome | Status |
| :--- | :--- | :--- | :--- | :--- |
| `SMK-01` | Reset & Count | Async reset, count `0–15`, wraparound, mid-cycle reset, 20-cycle count | `count == 4` at end; `SMOKE TEST PASSED` | **Passed** (`446000 ps`) |

### B. Python Reference Models (`model/test_hamming.py`, `model/secded_ref.py`)
| ID | Test Case | Trials | Expected Outcome | Status |
| :--- | :--- | :--- | :--- | :--- |
| `PY-01` | No-error encode/decode | 1,000 random 32-bit words | `ok`, decoded data matches input | **Passed** (100%) |
| `PY-02` | Exhaustive 1-bit flips | 200 words × 39 positions (7,800) | `single`, 100% corrected | **Passed** (100%) |
| `PY-03` | Random 2-bit flips | 10,000 trials | `double`, detected & not corrected | **Passed** (100%) |
| `PY-04` | Random 3-bit flips (limit check) | 10,000 trials | Demonstrates $d_{\min}=4$ aliasing limit | **Observed** (69.28% miscorrected / 30.72% `double`) |
| `PY-05` | RTL bit-map cross-check (`secded_ref.py`) | 200 words × (0-bit, all 39 1-bit, 2-bit) | Matches `cw[0..38]` RTL layout | **Passed** |

### C. `(39,32)` SECDED Codec RTL (`tb/tb_secded.sv`)
| ID | Test Case | Coverage | Expected Outcome | Status |
| :--- | :--- | :--- | :--- | :--- |
| `CODEC-01` | Clean pass-through | Baseline (`32'hA5A5_5A3C`) | `data_out == data_in`, `single_err = 0`, `double_err = 0` | **Passed** |
| `CODEC-02` | Exhaustive 1-bit injection | All **39 / 39** bit positions | `data_out == data_in`, `single_err = 1`, `double_err = 0` | **Passed** |
| `CODEC-03` | Exhaustive 2-bit injection | All **741 / 741** bit pairs | `single_err = 0`, `double_err = 1` | **Passed** |

### D. Integrated Memory, Scrubber & TMR FSM (`tb/tb_ecc_mem_tmr.sv`)
| ID | Test Case | Stimulus | Expected Outcome | Status |
| :--- | :--- | :--- | :--- | :--- |
| `MEM-01` | Normal write & read | Write `32'hDEAD_BEEF` at `addr 2`, read back | `rdata == 32'hDEAD_BEEF`, `rvalid = 1`, `single_err = 0`, `double_err = 0` | **Passed** |
| `MEM-02` | 1-bit SEU + background scrub | Flip `dut.mem[4]` bit 17; assert `scrub_en` for 50 cycles; read `addr 4` | `scrub_fix` pulses; follow-up read returns `32'hCAFE_1234` with `single_err = 0` | **Passed** |
| `MEM-03` | 2-bit SEU detection | Flip `dut.mem[9]` bits 3 and 22; read `addr 9` | `double_err = 1`, `single_err = 0` | **Passed** |
| `TMR-01` | TMR FSM fault injection & recovery | `force dut.u_fsm_a.state = 2'd1`, check `tmr_err`, `release`, write/read `addr 7` | `tmr_err = 1` during fault, clears after release; `32'h1357_2468` writes/reads cleanly | **Passed** (`820000 ps`) |

---

## 4. Pass / Fail Criteria
- Zero compilation errors under `iverilog -Wall -g2012`.
- All self-checking assertions pass with `Total failures: 0` and `ALL TESTS PASSED`.
- Waveform inspection confirms `rvalid`, `scrub_fix`, `single_err`, `double_err`, and `tmr_err` timing relationships.

---

## 5. Known Scope & Limitations
- **Multi-bit upsets ($\ge 3$ bits):** Not guaranteed to be detected or corrected by a $d_{\min}=4$ SECDED code.
- **Voter redundancy:** `u_voter` is a single shared 2-of-3 voter; production rad-hard implementations triplicate voters as well (see XAPP197 in `docs/reading_notes.md`).
- **Abstraction level:** Verified at RTL behavioral/functional level; synthesis, physical bit-interleaving, and gate-level timing are out of scope.
