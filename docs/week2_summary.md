# Week 2 Summary — (39,32) SECDED RTL & Verification

## Completed Work

### 1. SystemVerilog RTL (`rtl/secded_39_32.sv`)
- Implemented `(39,32)` extended Hamming `secded_encoder` and `secded_decoder` modules using 0-based RTL bit indexing:
  - Hamming positions `1..38` mapped to `cw[0..37]` (parity bits at `cw[0,1,3,7,15,31]`)
  - Overall parity bit (`p0` / `p39`) mapped to `cw[38]`
- Implemented syndrome (`syn[5:0]`) and overall parity (`overall_p`) decoding logic to distinguish no-error, correctable single-bit error (`single_err = 1`), and uncorrectable double-bit error (`double_err = 1`).

### 2. Exhaustive RTL Verification (`tb/tb_secded.sv`, `sim/secded_waveform.png`)
Verified on EDA Playground using **Icarus Verilog 12.0** (`-Wall -g2012`):

| Test Scenario | Coverage | Result |
| :--- | :--- | :--- |
| No-error pass-through | Baseline | `data_out == data_in`, `single_err = 0`, `double_err = 0` |
| Single-bit error injection | 39 / 39 positions (exhaustive) | 100% corrected (`single_err = 1`, `double_err = 0`) |
| Double-bit error injection | 741 / 741 bit pairs (exhaustive) | 100% detected (`single_err = 0`, `double_err = 1`) |

- **Simulation Outcome:** `Total failures: 0` (`ALL TESTS PASSED`, `0s–782s` run)
- **Waveform Evidence:** `sim/secded_waveform.png`

### 3. Python RTL Reference Cross-Check (`model/secded_ref.py`)
- Implemented a 0-based Python reference encoder/decoder matching `rtl/secded_39_32.sv`.
- Verified `200` random 32-bit words across 0-bit, all `39` single-bit, and sampled 2-bit error injections (`PASS`).

### 4. Radiation & SEU Literature Notes (`docs/reading_notes.md`)
- Completed the first half of P. E. Dodd and L. W. Massengill (2003), *"Basic Mechanisms and Modeling of Single-Event Upset in Digital Microelectronics"* (IEEE Transactions on Nuclear Science, 50(3), pp. 583–602), connecting SEU charge-collection mechanisms to memory scrubbing and TMR protection.

## Next Steps
- Complete the second half of Dodd & Massengill (2003) notes in `docs/reading_notes.md`.
- Implement and verify `rtl/ecc_mem_tmr.sv` and `tb/tb_ecc_mem_tmr.sv` (SECDED-protected memory array, scrubbing controller, and TMR control FSM with 2-of-3 majority voter).
