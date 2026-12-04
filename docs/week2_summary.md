# Week 2 Summary — (39,32) SECDED, Scrubber & TMR Control FSM

## Completed Work

### 1. `(39,32)` SECDED Encoder & Decoder (`rtl/secded_39_32.sv`, `tb/tb_secded.sv`)
- Implemented 0-based `(39,32)` extended Hamming encoder/decoder (`cw[0..37]` for Hamming bits `1..38`, `cw[38]` for overall parity).
- Exhaustively verified no-error pass-through, all **39/39** single-bit error corrections, and all **741/741** double-bit error detections in Icarus Verilog 12.0 (`Total failures: 0`, `ALL TESTS PASSED`).
- Cross-checked against `model/secded_ref.py` across 200 random 32-bit words (`PASS`).

### 2. SECDED Memory, Scrubber & TMR FSM (`rtl/ecc_mem_tmr.sv`, `tb/tb_ecc_mem_tmr.sv`)
- Wrapped a `16 × 39`-bit synchronous memory array with `secded_encoder` and `secded_decoder`.
- Added a background scrubber (`S_IDLE → S_SCRUB_RD → S_SCRUB_WB`) that sweeps addresses and writes back corrected 1-bit codewords (`scrub_fix` pulse).
- Triplicated `ctrl_fsm` (`u_fsm_a`, `u_fsm_b`, `u_fsm_c`) with a 2-of-3 `tmr_voter` and `tmr_err` disagreement flag.
- Verified normal read/write, 1-bit memory fault + scrub repair, 2-bit uncorrectable error detection, and forced TMR FSM copy fault injection + resynchronization (`Total failures: 0`, `$finish` at `820000 ps`).

### 3. Literature Notes (`docs/reading_notes.md`)
- Completed Part 1 of Dodd & Massengill (2003) on SEU charge-collection mechanisms and $Q_{\text{crit}}$, connecting them directly to memory scrubbing and TMR control protection.
