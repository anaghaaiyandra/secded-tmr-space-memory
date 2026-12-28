### Preserving TMR During Synthesis (`keep` vs. `dont_touch` vs. `-noflatten`)
- **`(* keep *)`:** Synthesis attribute (Yosys/Vivado) that protects a specific wire or register from being removed during synthesis, though it may not persist into place-and-route.
- **`(* dont_touch *)`:** Stricter attribute (Vivado/ASIC flows) that persists through both synthesis and place-and-route so neither tool merges redundant nets or registers.
- **`-noflatten`:** Yosys synthesis flag (`synth_ice40 -noflatten`) that keeps module boundaries intact so `opt_merge` cannot collapse identical submodules like `u_fsm_a/b/c` into one.
- **Takeaway:** Always inspect post-synthesis stats and netlists—writing TMR in RTL guarantees redundancy in simulation, not automatically in hardware.
