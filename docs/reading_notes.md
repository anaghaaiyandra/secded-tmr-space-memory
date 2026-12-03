# Reading Notes — Error-Correcting Codes & Single-Event Upsets

## 1. Hamming (1950) — SEC & SECDED Foundations
**Reference:** R. W. Hamming, ["Error Detecting and Error Correcting Codes,"](https://zoo.cs.yale.edu/classes/cs323/doc/Hamming.pdf) *Bell System Technical Journal*, 29(2), pp. 147–160, 1950.

- **Minimum Hamming Distance ($d_{\min}$):**
  - $d_{\min} = 2$: Single-error detection (SED) via a single overall parity bit.
  - $d_{\min} = 3$: Single-error correction (SEC) — any 1-bit flip stays closer to the original codeword than to any other valid codeword.
  - $d_{\min} = 4$: Single-error correction, double-error detection (SECDED) — adding an overall parity bit (`p0` / `p39`) distinguishes 1-bit errors (odd overall parity) from 2-bit errors (even overall parity, non-zero syndrome).
- **Power-of-Two Parity Placement:** Parity bits sit at 1-based positions $1, 2, 4, 8, 16, 32, \dots$ so that the binary syndrome directly equals the 1-based index of a single-bit error.
- **Project Mapping:** Used directly in our `(39,32)` extended Hamming implementation (`6` Hamming parity bits + `1` overall parity bit = `7` check bits for `32` data bits).

---

## 2. Hsiao (1970) — Hardware Trade-Offs & Odd-Weight-Column SECDED
**Reference:** M. Y. Hsiao, ["A Class of Optimal Minimum Odd-Weight-Column SEC-DED Codes,"](https://www.semanticscholar.org/paper/A-class-of-optimal-minimum-odd-weight-column-codes-Hsiao/b79a1ae269ee601f21882eeadd31d62d1b37e3a0) *IBM Journal of Research and Development*, 14(4), pp. 395–401, 1970.

- **Bottleneck in Classical Hamming SECDED:** Classical extended Hamming codes require an all-1s row in the $H$-matrix to compute overall parity, creating a wide XOR tree (38–39 inputs) on the critical path.
- **Hsiao Optimization:**
  - Eliminates the separate all-1s row by choosing $H$-matrix columns with **odd weight** (each data bit participates in an odd number of parity checks).
  - Double-error detection is inferred from the parity of the syndrome bits themselves rather than a dedicated global parity tree.
  - Minimizing the total number of `1`s in the $H$-matrix balances XOR tree depth across parity equations, reducing gate count and combinational delay.
- **Design Takeaway:** Classical extended Hamming is simpler to index and verify by hand (used in `rtl/secded_39_32.sv`), while Hsiao codes are preferred in high-speed SRAM/cache pipelines where parity-tree depth limits clock frequency.

---

## 3. MIT 18.200 — Syndrome Decoding & Error Limits
- **Syndrome Vector ($s = H \cdot r^T$):**
  - $s = 0$, overall parity $= 0$ $\rightarrow$ No error (`ok`).
  - $s \neq 0$, overall parity $= 1$ $\rightarrow$ Single-bit error in Hamming bits `1..38` (correctable).
  - $s = 0$, overall parity $= 1$ $\rightarrow$ Single-bit error in the overall parity bit `p39` (correctable).
  - $s \neq 0$, overall parity $= 0$ $\rightarrow$ Double-bit error (`double_err`, uncorrectable).
- **Triple-Bit & Higher-Order Errors:** Because $d_{\min} = 4$, 3-bit flips can alias onto valid single-bit syndromes and be miscorrected (~69.28% misclassified as `single` in our 10,000-trial `model/test_hamming.py` run), motivating **memory scrubbing** so single-bit upsets do not accumulate into multi-bit errors.

---

## 4. Dodd & Massengill (2003) — Single-Event Upset (SEU) Mechanisms *(In Progress — Part 1 Complete)*
**Reference:** P. E. Dodd and L. W. Massengill, ["Basic Mechanisms and Modeling of Single-Event Upset in Digital Microelectronics,"](https://www.semanticscholar.org/paper/Basic-mechanisms-and-modeling-of-single-event-upset-Dodd-Massengill/9b7ddcd5b5816ab62f9b95b24c04e4dc5492953d) *IEEE Transactions on Nuclear Science*, 50(3), pp. 583–602, 2003.

### Part 1: Physical Mechanisms & Charge Collection *(Completed)*
- **Ionizing Particle Strike:** A high-energy ion or nuclear recoil passing through silicon generates a dense track of electron-hole pairs along its path.
- **Charge Collection Phases:**
  1. **Drift & Funneling:** Electric fields near reverse-biased p-n junctions (such as an off-state MOSFET drain) rapidly sweep carriers, temporarily distorting depletion potential ("field funneling") and extending collection deeper into the substrate.
  2. **Diffusion:** Remaining carriers diffuse over a longer timescale, contributing a slower tail to the transient current pulse.
- **Critical Charge ($Q_{\text{crit}}$):** An upset occurs in a storage node (SRAM cell or flip-flop) when the collected charge $Q_{\text{coll}}$ exceeds $Q_{\text{crit}}$, flipping the stored logic state.
- **Architectural Implication for This Project:**
  - **Memory Array (SRAM):** Protected against single-bit SEUs by `(39,32)` SECDED encoding/decoding plus periodic **scrubbing** to clear single-bit upsets before a second strike creates an uncorrectable double-bit error.
  - **Control Logic (FSM):** Storage flip-flops in the controller cannot be protected by data ECC alone, motivating **Triple Modular Redundancy (TMR)** with majority voting.

### Part 2: Technology Scaling & SEU Modeling *(Pending)*
- *To be completed:* Technology-scaling trends (shrinking $Q_{\text{crit}}$, multi-bit upsets) and circuit/device-level SEU modeling approaches.
