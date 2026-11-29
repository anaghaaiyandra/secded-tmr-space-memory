# Week 1 Reading Notes

## Sources & References
1. R. W. Hamming, "Error Detecting and Error Correcting Codes," *The Bell System Technical Journal*, vol. 29, no. 2, pp. 147–160, April 1950.  
   https://archive.org/details/bstj29-2-147
2. Xilinx/AMD, "Single Error Correction and Double Error Detection (SECDED)," application note.  
   https://docs.amd.com/api/khub/documents/zAw4Jht5U2KgU14jtl39~A/content
3. 3Blue1Brown — *Hamming Codes and Error Correction*
4. MIT 18.200 — *Lecture 19: Error-Correcting Codes—Hamming Codes*

## Additional Reading
5. M. Y. Hsiao, "A Class of Optimal Minimum Odd-weight-column SEC-DED Codes," *IBM Journal of Research and Development*, vol. 14, no. 4, pp. 395–401, July 1970. DOI: `10.1147/rd.144.0395`  
   https://ieeexplore.ieee.org/document/5391627

## Key Takeaways
1. **Power-of-2 parity placement:** Parity bits sit at 1-based positions `1, 2, 4, 8, ...` (`2^k`) so each parity bit has only a single `1` in its binary index. That keeps every parity check independent and lets each parity bit cover all positions sharing that bit in their binary index (e.g., `p1` covers `1, 3, 5, 7, ...`).
2. **Syndrome decoding:** Recomputing each parity check (`s1, s2, s4, ...`) yields a binary syndrome equal to the 1-based index of a single-bit error, or `0` when no error is present in the Hamming positions.
3. **Overall parity (`p0` / `p39`) for SECDED:** Plain Hamming is single-error correcting (SEC) only—two bit flips produce a non-zero syndrome and would be miscorrected. Adding an overall parity bit (XOR of all Hamming bits, e.g., positions `1..15` in `(16,11)` or `1..38` in `(39,32)`) separates 1-bit errors (overall parity fails, non-zero syndrome), overall-parity-only flips (overall parity fails, syndrome `= 0`), and 2-bit errors (overall parity passes, non-zero syndrome).
4. **Triple-bit error limitation:** Three bit flips flip an odd number of bits, so the overall parity check fails just like a 1-bit error. If the resulting syndrome lands within the valid codeword range (e.g., `1..38` in `(39,32)`), the decoder miscorrects.
5. **Hand-worked `(15,11)` + `p0` check (`docs/hamming15_11_worked.pdf`):** Encoding data `10110100110` gives parity bits `p1=1, p2=1, p4=0, p8=1` and overall parity `p0=1` (even total parity: ten `1`s). Flipping position `11` (`0` → `1`) causes parity checks `i`, `ii`, and `iv` to fail while `iii` passes, pinpointing and restoring position `11`.
6. **Hsiao vs. standard extended Hamming:** Standard extended Hamming adds a separate overall parity bit, which creates one wide XOR tree across all bits. Hsiao codes instead use minimum odd-weight columns in the parity-check matrix $H$ with balanced row weights—eliminating the separate overall-parity tree, reducing total XOR gates, and equalizing logic depth in hardware.

## Note on Preparation
- These study notes were prepared with AI assistance and adapted to the project's chosen `(39,32)` extended Hamming SECDED layout.
- The `0x00000001` encoding example and position-5 error test (in `docs/hamming_map.md` and `docs/Hamming_codes_39_32_notes.pdf`) are illustrative worked calculations, not examples quoted from the papers above.
- Hsiao's paper was read as background; a Hsiao parity-check matrix is not implemented in these notes.
