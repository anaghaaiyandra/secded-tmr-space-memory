# Reading Notes — Error-Correcting Codes, SEUs, Scrubbing & TMR

## 1. Hamming (1950) — SEC & SECDED Foundations *(Completed)*
**Reference:** R. W. Hamming, ["Error Detecting and Error Correcting Codes,"](https://zoo.cs.yale.edu/classes/cs323/doc/Hamming.pdf) *Bell System Technical Journal*, 29(2), pp. 147–160, 1950.

- **Minimum Hamming Distance ($d_{\min}$):**
  - $d_{\min} = 2$: Single-error detection (SED) via a single overall parity bit.
  - $d_{\min} = 3$: Single-error correction (SEC) — any 1-bit flip stays closer to the original codeword than to any other valid codeword.
  - $d_{\min} = 4$: Single-error correction, double-error detection (SECDED) — adding an overall parity bit (`p0` / `p39`) distinguishes 1-bit errors (odd overall parity) from 2-bit errors (even overall parity, non-zero syndrome).
- **Power-of-Two Parity Placement:** Parity bits sit at 1-based positions $1, 2, 4, 8, 16, 32, \dots$ so that the binary syndrome directly equals the 1-based index of a single-bit error.
- **Project Mapping:** Used directly in `rtl/secded_39_32.sv` (`6` Hamming parity bits + `1` overall parity bit = `7` check bits for `32` data bits).

---

## 2. Hsiao (1970) — Hardware Trade-Offs & Odd-Weight-Column SECDED *(Completed)*
**Reference:** M. Y. Hsiao, ["A Class of Optimal Minimum Odd-Weight-Column SEC-DED Codes,"](https://www.semanticscholar.org/paper/A-class-of-optimal-minimum-odd-weight-column-codes-Hsiao/b79a1ae269ee601f21882eeadd31d62d1b37e3a0) *IBM Journal of Research and Development*, 14(4), pp. 395–401, 1970.

- **Bottleneck in Classical Hamming SECDED:** Classical extended Hamming codes require an all-1s row in the $H$-matrix to compute overall parity, creating a wide XOR tree (38–39 inputs) on the critical path.
- **Hsiao Optimization:**
  - Eliminates the separate all-1s row by choosing $H$-matrix columns with **odd weight** (each data bit participates in an odd number of parity checks).
  - Double-error detection is inferred from the parity of the syndrome bits themselves rather than a dedicated global parity tree.
  - Minimizing the total number of `1`s in the $H$-matrix balances XOR tree depth across parity equations, reducing gate count and combinational delay.
- **Design Takeaway:** Classical extended Hamming is simpler to index and verify by hand (used in `rtl/secded_39_32.sv`), while Hsiao codes are preferred in high-speed SRAM/cache pipelines where parity-tree depth limits clock frequency.

---

## 3. Dodd & Massengill (2003) — Single-Event Upset (SEU) Mechanisms *(In Progress — Part 1 Complete)*
**Reference:** P. E. Dodd and L. W. Massengill, ["Basic Mechanisms and Modeling of Single-Event Upset in Digital Microelectronics,"](https://www.semanticscholar.org/paper/Basic-mechanisms-and-modeling-of-single-event-upset-Dodd-Massengill/9b7ddcd5b5816ab62f9b95b24c04e4dc5492953d) *IEEE Transactions on Nuclear Science*, 50(3), pp. 583–602, 2003.

### Part 1: Physical Mechanisms & Charge Collection *(Completed)*
- **Ionizing Particle Strike:** A high-energy ion or nuclear recoil passing through silicon generates a dense track of electron-hole pairs along its path.
- **Charge Collection Phases:**
  1. **Drift & Funneling:** Electric fields near reverse-biased p-n junctions (such as an off-state MOSFET drain) rapidly sweep carriers, temporarily distorting depletion potential ("field funneling") and extending collection deeper into the substrate.
  2. **Diffusion:** Remaining carriers diffuse over a longer timescale, contributing a slower tail to the transient current pulse.
- **Critical Charge ($Q_{\text{crit}}$):** An upset occurs in a storage node (SRAM cell or flip-flop) when the collected charge $Q_{\text{coll}}$ exceeds $Q_{\text{crit}}$, flipping the stored logic state.
- **Architectural Implication for `rtl/ecc_mem_tmr.sv`:**
  - **Memory Array:** Protected against single-bit SEUs by `(39,32)` SECDED plus background **scrubbing** to clear 1-bit upsets before a second strike creates an uncorrectable double-bit error.
  - **Control Logic (FSM):** Controller flip-flops cannot be protected by data ECC alone, motivating **Triple Modular Redundancy (TMR)** with majority voting.

### Part 2: Technology Scaling & SEU Modeling *(To Read)*
- Focus areas: shrinking $Q_{\text{crit}}$ with process scaling, multi-bit upsets (MBUs), and circuit/device-level SEU modeling.

---

## 4. TMR & Scrubbing References *(Queued Reading for `rtl/ecc_mem_tmr.sv`)*

### Lyons & Vanderkulk (1962) — Triple Modular Redundancy Theory
**Reference:** R. E. Lyons and W. Vanderkulk, ["The Use of Triple-Modular Redundancy to Improve Computer Reliability,"](https://www.semanticscholar.org/paper/The-Use-of-Triple-Modular-Redundancy-to-Improve-Lyons-Vanderkulk/f5f55715b9dd1a2feef9d4711b19a2fa6355f43f) *IBM Journal of Research and Development*, 6(2), pp. 200–209, 1962.
- **Why it applies:** Establishes the 2-of-3 majority voting principle (`(a & b) | (b & c) | (a & c)`) and TMR reliability ($R_{\text{TMR}} = 3R_M^2 - 2R_M^3$) used in `tmr_voter` inside `rtl/ecc_mem_tmr.sv`.

### Carmichael (2006) — TMR State-Machine Design Techniques
**Reference:** C. Carmichael, ["Triple Module Redundancy Design Techniques for Virtex FPGAs" (XAPP197),](https://docs.amd.com/v/u/en-US/xapp197) Xilinx Application Note, 2006.
- **Why it applies:** Covers triplicating finite-state machines (`u_fsm_a`, `u_fsm_b`, `u_fsm_c`), voting on registered feedback paths, and why production rad-hard designs also triplicate voters to eliminate single points of failure.

### Saleh, Serrano & Patel (1990) — Memory Scrubbing Reliability
**Reference:** A. M. Saleh, J. J. Serrano, and J. H. Patel, ["Reliability of Scrubbing Recovery-Techniques for Memory Systems,"](https://www.semanticscholar.org/paper/22ff6bcb993880d6ea958d6d3d27d0189e702bd6) *IEEE Transactions on Reliability*, 39(1), pp. 114–122, Apr. 1990.
- **Why it applies:** Models how periodic background scrubbing (`S_IDLE → S_SCRUB_RD → S_SCRUB_WB`) improves Mean Time To Failure (MTTF) in ECC-protected memories exposed to transient bit flips.

---

## Yosys Synthesis & Post-Synthesis TMR Notes

### 1. Why Synthesis Optimizes Away Manual TMR (`opt_merge`)
In Yosys, the `opt` macro invokes `opt_expr`, `opt_merge`, `opt_muxtree`, `opt_reduce`, `opt_dff`, and `opt_clean`. Specifically, `opt_merge` identifies cells with identical types and identical input signals and merges them into a single cell to save area.

**Observation in this repo (`yosys_stat.log`):**
- Target: Lattice iCE40 (`synth_ice40 -top ecc_mem_tmr`), Yosys 0.72+120
- Result: **809 `SB_LUT4`**, **709 `SB_DFF*`** (707 `SB_DFFER` + 2 `SB_DFFR`), **15 `SB_CARRY`**, 0 errors, 0 latches, 0 logic loops
- During `OPT_MERGE` (step `3.39.3`), Yosys removed **712 duplicate cells**, collapsing the three triplicated 2-bit `ctrl_fsm` state registers (`u_fsm_a`, `u_fsm_b`, `u_fsm_c`) down into a **single 2-bit FSM** (`2 SB_DFFR` instead of `6`).
- Meanwhile, `WREDUCE` trimmed the 9-bit `tmr_voter` bus down to 7 active bits because the upper 2 bits were unused.
- The `16 × 39`-bit `mem` array mapped to **624 `SB_DFFER`** flip-flops instead of Block RAM (`SB_RAM40_4K`).

**Takeaway:** Writing TMR in RTL guarantees *functional* redundancy in simulation, not *physical* redundancy after synthesis. Every fault-tolerant design must be audited at the post-synthesis netlist level.

### 2. Preventing Redundancy Removal (`keep` vs. `dont_touch`)
- **`KEEP` (synthesis-only):** Tells the synthesis tool not to optimize away a specific net or register during synthesis, but is not guaranteed to persist into place-and-route.
- **`DONT_TOUCH` (synthesis + implementation):** Preserves hierarchy, nets, and registers through both synthesis and place-and-route so neither tool merges redundant TMR branches.
- **Commercial vs. Open-Source Flows:** Commercial rad-hard flows (e.g., Synplify with `syn_radhardlevel="tmr"`) automate TMR insertion and protection. In open-source Yosys, you either apply `(* keep *)` attributes in RTLIL/SystemVerilog or insert TMR *after* optimization passes (e.g., research efforts like **TaMaRa**).

### 3. Why Memory Array Inferred as Registers Instead of BRAM
- The `mem` array (`16 × 39` bits = 624 bits) has an asynchronous reset (`rst_n`) on the same `always_ff` block in `ecc_mem_tmr.sv`.
- Most FPGA Block RAM primitives (like iCE40 `SB_RAM40_4K`) do **not** support async reset on the memory array itself, so Yosys cleanly falls back to `SB_DFFER` flip-flops (`Warning: Replacing memory \mem with list of registers`).

### 4. References Added
- YosysHQ Documentation — *Optimization passes (`opt`, `opt_merge`)*: https://yosyshq.readthedocs.io/projects/yosys/en/stable/using_yosys/synthesis/opt.html
- Mel Young, YosysHQ Blog (Jul 2025) — *TaMaRa: Towards a Triple Modular Redundancy Pass for Yosys*: https://blog.yosyshq.com/p/tamara-towards-a-triple-modular-redundancy-pass-for-yosys/
- AMD/Xilinx UG949 — *Synthesis Attributes: `KEEP` and `DONT_TOUCH`*: https://docs.amd.com/r/en-US/ug949-vivado-design-methodology/KEEP-and-DONT_TOUCH
- R. Giordano, S. Perrella, D. Barbieri (2018) — *Radiation-Tolerant, High-Speed Serial Link Design with SRAM-Based FPGAs*, arXiv:1806.10677
- DLR (2019) — *Radiation Tolerant Electronics* (Special Issue compilation covering ECC, TMR, and scrubbing on FPGAs): https://elib.dlr.de/129456/1/Radiation%20Tolerant%20Electronics.pdf
