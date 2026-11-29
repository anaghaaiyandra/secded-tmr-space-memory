# Week 1 Progress Summary

## Completed
- [x] **Day 1 — Repo & Simulator Flow:** Created `secded-tmr-space-memory` with `rtl/`, `tb/`, `model/`, `docs/`, `sim/`; simulated `rtl/counter.sv` + `tb/tb_counter.sv` on EDA Playground (`iverilog -Wall -g2012`), passed `SMOKE TEST PASSED` (`446000 ps`), and saved `sim/counter_waveform.png`.
- [x] **Day 2 — Hamming Fundamentals:** Studied Hamming codes (3Blue1Brown, MIT 18.200, Hamming 1950, Hsiao 1970), wrote `docs/reading_notes.md`, and worked a full `(15,11)` + `p0` SECDED encode/decode example by hand in `docs/hamming15_11_worked.pdf`.
- [x] **Day 3 — (39,32) Layout & Decision Table:** Mapped all 39 bit positions, parity groups, and the 5-case SECDED syndrome decision table in `docs/hamming_map.md` and `docs/Hamming_codes_39_32_notes.pdf`, verified with a worked `0x00000001` example.
- [x] **Day 4 — Python Golden Model:** Implemented `encode()` and `decode()` in `model/hamming.py` and verified all fault scenarios in `model/test_hamming.py` (100% single-bit correction, 100% double-bit detection, 69.28% triple-bit miscorrection rate).

## Next Up
- [ ] **Day 5:** Draft `docs/verification_plan.md` and generate `vectors.hex`.
- [ ] **Day 6 (Stretch):** Write `rtl/ecc_encoder.sv` and verify against `vectors.hex`.
- [ ] **Day 7:** Complete the Section 7 quiz from memory and finalize Week 1 commits.
