# BMU Phase 1 – Verification Plan

**DUT:** `bmu_top` (RISC-V 32-bit Bit Manipulation Unit, Zba / Zbb / Zbs)
**Methodology:** UVM 1.2, Synopsys VCS + Verdi
**Golden reference:** `BMU_Phase1_Specification.md`

| Section | Owner |
|---|---|
| 1. Features under test | Student B |
| 2. Interface protocol | Student A |
| 3. Corner cases and boundary conditions | Student B |
| 4. Stimulus strategy | Student A |
| 5. Checking strategy (scoreboard) | Student B |
| 6. Coverage matrix | Student B |

---

## 1. Features Under Test

### 1.1 Operations (`bmu_pkg::bmu_op_e`)

Behaviour is taken from the specification; the reference column gives its section.

| Operation | Opcode | Extension | Behaviour | Spec |
|---|:-:|:-:|---|:-:|
| `BMU_SH1ADD` | 0 | Zba | `rd = (rs1 << 1) + rs2`, mod 2³² | 5.1 |
| `BMU_SH2ADD` | 1 | Zba | `rd = (rs1 << 2) + rs2`, mod 2³² | 5.1 |
| `BMU_SH3ADD` | 2 | Zba | `rd = (rs1 << 3) + rs2`, mod 2³² | 5.1 |
| `BMU_ANDN` | 3 | Zbb | `rs1 & ~rs2` | 4 |
| `BMU_ORN` | 4 | Zbb | `rs1 \| ~rs2` | 4 |
| `BMU_XNOR` | 5 | Zbb | `~(rs1 ^ rs2)` | 4 |
| `BMU_CLZ` | 6 | Zbb | Leading zeros from bit 31; 32 if `rs1 = 0` | 5.2 |
| `BMU_CTZ` | 7 | Zbb | Trailing zeros from bit 0; 32 if `rs1 = 0` | 5.2 |
| `BMU_CPOP` | 8 | Zbb | Number of set bits, 0 to 32 | 5.2 |
| `BMU_SEXT_B` | 9 | Zbb | Bit 7 replicated into `[31:8]`, `rs1[7:0]` passed through | 5.2 |
| `BMU_SEXT_H` | 10 | Zbb | Bit 15 replicated into `[31:16]`, `rs1[15:0]` passed through | 5.2 |
| `BMU_MIN` | 11 | Zbb | Signed minimum of `rs1`, `rs2` | 5.3 |
| `BMU_MAX` | 12 | Zbb | Signed maximum of `rs1`, `rs2` | 5.3 |
| `BMU_MINU` | 13 | Zbb | Unsigned minimum | 5.3 |
| `BMU_MAXU` | 14 | Zbb | Unsigned maximum | 5.3 |
| `BMU_ROL` | 15 | Zbb | Rotate `rs1` left by `rs2[4:0]`; shift 0 returns `rs1` | 5.4 |
| `BMU_ROR` | 16 | Zbb | Rotate `rs1` right by `rs2[4:0]`; shift 0 returns `rs1` | 5.4 |
| `BMU_REV8` | 17 | Zbb | Byte order of `rs1` reversed | 5.4 |
| `BMU_BSET` | 18 | Zbs | `rs1 \| (1 << rs2[4:0])` | 5.5 |
| `BMU_BCLR` | 19 | Zbs | `rs1 & ~(1 << rs2[4:0])` | 5.5 |
| `BMU_BINV` | 20 | Zbs | `rs1 ^ (1 << rs2[4:0])` | 5.5 |
| `BMU_BEXT` | 21 | Zbs | `{31'b0, rs1[rs2[4:0]]}` | 5.5 |
| `BMU_NOP` | 63 | Control | Returns 0, whatever the operands | 4 |

### 1.2 Interface features

| ID | Feature | Spec | Checked by |
|---|---|:-:|---|
| F1 | 1-cycle latency | 3 | Scoreboard pairs inputs of edge T with outputs of edge T+1 |
| F2 | Throughput of 1 operation per cycle | 3 | Back-to-back traffic in `bmu_corner_seq`, `bmu_pipeline_seq` |
| F3 | `valid_o` low on idle cycles | 3 | Scoreboard expects `valid_o = 0` when `valid = 0` |
| F4 | `rd_o` holds its last result while `valid_i = 0` | 2.1, 3 | Scoreboard hold rule; `bmu_pipeline_seq` (1-cycle and 20-cycle idle) |
| F5 | Operands ignored while `valid_i = 0` | 2.1 | Idle items carry random `op`, `rs1`, `rs2` |
| F6 | While `rst_n = 0`: `valid_o = 0`, `rd_o = 0` | 3 | Scoreboard reset rule; `bmu_reset_seq` |
| F7 | Recovery after reset | 3 | `bmu_reset_seq` operations after reset |
| F8 | Only `rs2[4:0]` used by rotate and single-bit ops | 2.1 | `bmu_shamt_sweep_seq` with garbage in `rs2[31:5]` |

---

## 2. Interface Protocol

### 2.1 Signals

| Signal | Dir | Width | Rule to verify |
|---|:-:|:-:|---|
| `clk` | in | 1 | All sampling on the rising edge. 100 MHz in the testbench |
| `rst_n` | in | 1 | Asynchronous, active-low |
| `valid_i` | in | 1 | When 1, `op_i`, `rs1_i` and `rs2_i` are captured on the rising edge |
| `op_i` | in | 6 | `bmu_op_e`: 22 operations (0–21) and `BMU_NOP` (63) |
| `rs1_i` | in | 32 | Operand 1 |
| `rs2_i` | in | 32 | Operand 2. Only `rs2[4:0]` is used as shift amount / bit index |
| `valid_o` | out | 1 | Exactly 1 cycle after `valid_i = 1` |
| `rd_o` | out | 32 | Result 1 cycle after `valid_i = 1`. **Holds** when `valid_i = 0` |

### 2.2 Protocol rules (from spec section 3)

| ID | Rule | How the testbench exercises it |
|---|---|---|
| P1 | Fixed 1-cycle latency: inputs captured on edge T give outputs visible after edge T, sampled on edge T+1 | Monitor pairs inputs of edge T with outputs of edge T+1 (every item) |
| P2 | Throughput of 1 operation per cycle (back-to-back) | Driver sends one item per cycle with no gaps; `bmu_corner_seq`, `bmu_pipeline_seq` bursts |
| P3 | `valid_i = 0` → `valid_o = 0` on the next cycle | Idle cycles from `send_idle()`, random `valid` (about 10%), and driver idles when the sequencer is empty |
| P4 | `valid_i = 0` → `rd_o` **keeps the last result** | Single bubbles, 20-cycle idle after a known value, sanity cycle 11 |
| P5 | Operands must be ignored while `valid_i = 0` | Idle items put random values on `op_i`, `rs1_i`, `rs2_i` |
| P6 | While `rst_n = 0`: `valid_o = 0`, `rd_o = 0` | Power-on reset, and `bmu_reset_seq` with `valid_i = 1` during reset |
| P7 | Recovery after reset: normal operation on the first valid cycle | `bmu_reset_seq` sends idle and then valid operations after reset |
| P8 | Only `rs2[4:0]` is used for ROL / ROR / BSET / BCLR / BINV / BEXT | `bmu_shamt_sweep_seq` puts non-zero garbage in `rs2[31:5]` |

### 2.3 Testbench timing implementation

```
 time (ns)   0    10    20  25  30    40    50    60
 clk         ‾‾|__|‾‾|__|‾‾|__|‾‾|__|‾‾|__|‾‾|__|‾‾
 rst_n       ________________|‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾   released at 25 ns (mid-cycle)
 inputs      ---- idle ---------|== op1 ==|== op2 ==   driven 2 ns after an edge
 DUT capture                          ^40   ^50
 monitor                              in@40  out@50 -> item(op1)
```

- **Clock:** starts high, so the rising edges are at 10, 20, 30 ns and so on. Releasing reset at 25 ns is mid-cycle, so there is no race with an edge.
- **Driver (`drv_cb`):** output skew of 2 ns. Inputs change 2 ns after an edge and stay stable for the next edge.
- **Monitor (`mon_cb`):** input skew `#1step`. It reads the value just before the edge, which is exactly what the DUT flip-flops capture.
- **Monitor output:** one `bmu_seq_item` per cycle after reset, **including idle cycles**, so P3 and P4 can be checked. `rst_n = 0` in an item means reset was active at edge T or T+1, so the expected outputs are the reset values.

### 2.4 Protocol results so far

| Check | Result |
|---|---|
| Sanity sequence (Task 3), cycles 1–10 | 10/10 match the expected table (latency and back-to-back confirmed) |
| Sanity cycle 11 (P4, hold) | **Mismatch:** `rd_o = 0x00000000`, expected `0x78563412`. DUT clears `rd_o` when `valid_i = 0` (see Bug Report) |
| Full regression run (`bmu_regression_test`) | 7639 monitored cycles, 0 UVM errors, 0 fatals, no timeout |

---

## 3. Corner Cases and Boundary Conditions

| Case | Operations | Expected result | Covered by |
|---|---|---|---|
| `rs1 = 0` | CLZ, CTZ | 32 | `bmu_count_seq`, `bmu_corner_seq` |
| `rs1 = 0` / `0xFFFFFFFF` | CPOP | 0 / 32 | `bmu_count_seq`, `bmu_corner_seq` |
| `rs1[31] = 1` | CLZ | 0 | `bmu_count_seq` (walking one), `bmu_corner_seq` |
| `rs1[0] = 1` | CTZ | 0 | `bmu_count_seq` (walking one), `bmu_corner_seq` |
| `rs1 = 0x80000000` | CTZ | 31 | `bmu_count_seq`, `bmu_corner_seq` |
| Walking one / walking zero / thermometer codes | CLZ, CTZ, CPOP | Count of leading / trailing zeros / set bits | `bmu_count_seq` |
| Byte sign bit 7 set / clear, bit 6 set / clear, garbage in `[31:8]` | SEXT_B | Bit 7 replicated, `[7:0]` passed through | `bmu_ext_addr_seq` |
| Halfword sign bit 15 set / clear, bit 14 set / clear, garbage in `[31:16]` | SEXT_H | Bit 15 replicated, `[15:0]` passed through | `bmu_ext_addr_seq` |
| Overflow and wrap-around (for example `0x80000000`, `0xFFFFFFFF`, `0xE0000001` as operands) | SH1ADD, SH2ADD, SH3ADD | Sum mod 2³² | `bmu_ext_addr_seq`, `bmu_corner_seq` |
| All sign combinations, both operand orders | MIN, MAX | Signed result | `bmu_minmax_seq` |
| `rs1 = rs2` | MIN, MAX, MINU, MAXU | The operand | `bmu_minmax_seq` |
| Signed and unsigned disagree (`0x80000000` vs `0x7FFFFFFF`, `0xFFFFFFFF` vs `0`) | MIN, MAX, MINU, MAXU | Signed and unsigned results differ | `bmu_minmax_seq`, `bmu_corner_seq` |
| Shift amount 0 | ROL, ROR | `rs1` returned | `bmu_shamt_sweep_seq`, `bmu_corner_seq` |
| Shift amount 31 | ROL, ROR, BSET, BCLR, BINV, BEXT | Bit 31 handled | `bmu_shamt_sweep_seq` |
| Garbage in `rs2[31:5]` | ROL, ROR, BSET, BCLR, BINV, BEXT | Ignored | `bmu_shamt_sweep_seq` |
| Byte reverse with distinct byte patterns | REV8 | Byte order reversed | `bmu_ext_addr_seq` |
| `rs1`, `rs2` all 0 / all 1 / alternating | ANDN, ORN, XNOR | Per formula | `bmu_ext_addr_seq` |
| NOP with non-zero operands | NOP | 0 | `bmu_ext_addr_seq` |
| Random operands on an idle cycle | All (`valid_i = 0`) | `rd_o` holds, operands ignored | `bmu_pipeline_seq`, `bmu_random_seq` |
| 20 idle cycles after a result | Any | `rd_o` holds the result | `bmu_pipeline_seq` |
| `valid_i = 1` during reset | Any | Ignored; `valid_o = 0`, `rd_o = 0` | `bmu_reset_seq` |
| `valid_i = 0` during reset | Any | `valid_o = 0`, `rd_o = 0` | `bmu_reset_seq` |
| Idle right after reset | Any | `rd_o = 0` | `bmu_reset_seq` |
| Back-to-back operations | All | One result per cycle | `bmu_corner_seq`, `bmu_pipeline_seq` |

---

## 4. Stimulus Strategy

### 4.1 Approach

Three layers of stimulus are used together, as in Lab 6:

1. **Directed tests:** exact values from the specification and the sanity table.
2. **Structured sweeps:** every operation × every corner value, every shift amount 0–31, walking-one and walking-zero patterns. These close the coverage bins that random stimulus hits slowly.
3. **Constrained-random tests:** large random runs with operands biased towards boundaries. These find bugs nobody thought of.

### 4.2 Transaction (`bmu_seq_item`) and constraints

| Field | Constraint | Purpose |
|---|---|---|
| `rst_n` | `soft rst_n == 1` | No reset unless a sequence asks for one |
| `valid` | `dist {1 := 9, 0 := 1}` | About 10% idle cycles inside random traffic (P3, P4, P5) |
| `op` | `[SH1ADD:BEXT] :/ 95, NOP := 5` | All 22 operations equally likely, NOP sometimes |
| `rs1`, `rs2` | 0, 1, 0x7FFFFFFF, 0x80000000, 0xFFFFFFFF get high weight; the rest of the 32-bit range shares the remaining weight | Boundary values appear often in random tests; the full range is still possible |

- Every constraint has a name, so a test can disable it with `constraint_mode(0)`.
- The distributions cover the whole 32-bit range, so inline `randomize() with {...}` never fails.

### 4.3 Sequences

| Sequence | Transactions | What it targets | Spec / protocol items |
|---|:-:|---|---|
| `bmu_sanity_seq` | 11 | Fixed 10 operations + 1 idle from the sanity table | Task 3, P1, P2, P4 |
| `bmu_corner_seq` | 2783 | All 23 ops × 11 × 11 corner values for (rs1, rs2) | Zero / max / sign boundaries for every op |
| `bmu_shamt_sweep_seq` | 1728 | ROL, ROR, BSET, BCLR, BINV, BEXT × shamt 0–31 × 9 patterns, including garbage in `rs2[31:5]` | 100% shift-amount coverage, P8 |
| `bmu_count_seq` | 390 | CLZ, CTZ, CPOP on zero, all ones, walking 1, walking 0, thermometer codes | CLZ(0) = 32, CTZ(0) = 32, CTZ(0x80000000) = 31, CPOP 0..32 |
| `bmu_minmax_seq` | 148 | MIN, MAX, MINU, MAXU: all sign combinations, both operand orders, equal operands, random pairs | Signed vs unsigned compare |
| `bmu_ext_addr_seq` | about 390 | SEXT_B/H around bits 7/6 and 15/14 with garbage upper bits; SHxADD overflow and wrap-around; REV8 patterns; ANDN/ORN/XNOR all-0/all-1/alternating; NOP | Spec 5.1, 5.2, 5.4 |
| `bmu_pipeline_seq` | about 200 | Burst through all ops, single bubbles, 20-cycle idle, alternating valid/idle, burst–idle–burst | P2, P3, P4, P5, pipeline transition coverage |
| `bmu_reset_seq` | 9 | Reset during traffic with `valid_i = 1`, idle after reset, recovery | P6, P7 |
| `bmu_random_seq` | 2000 (`+BMU_NUM_TXN`) | Fully constrained-random traffic | Everything, unknown bugs |
| `bmu_regression_seq` | about 7600 | All of the above in one run | Coverage closure |

### 4.4 Tests

| Test | Sequence |
|---|---|
| `bmu_sanity_test` | `bmu_sanity_seq` + self-check against the expected table |
| `bmu_corner_test` | `bmu_corner_seq` |
| `bmu_shamt_test` | `bmu_shamt_sweep_seq` |
| `bmu_count_test` | `bmu_count_seq` |
| `bmu_minmax_test` | `bmu_minmax_seq` |
| `bmu_ext_addr_test` | `bmu_ext_addr_seq` |
| `bmu_pipeline_test` | `bmu_pipeline_seq` |
| `bmu_reset_test` | `bmu_reset_seq` |
| `bmu_random_test` | `bmu_random_seq` (run with several seeds) |
| `bmu_regression_test` | `bmu_regression_seq` |

### 4.5 Regression and seeds

- Each test runs with `+ntb_random_seed=<n>`. The random test runs with several seeds, for example 1 to 10.
- Coverage from all runs is merged in `simv.vdb` and opened in Verdi (`make verdi_cov`).
- When a coverage hole is found, a directed item is added to the sequence that owns that feature, then the regression runs again.

### 4.6 Stimulus to coverage mapping

| Coverage goal (Task 4) | Main stimulus source |
|---|---|
| 100% opcodes | `bmu_corner_seq` (every op), `bmu_pipeline_seq` burst, random |
| 100% shift amount 0–31 for rotate / single-bit ops | `bmu_shamt_sweep_seq` |
| > 90% corner values | `bmu_corner_seq`, `bmu_count_seq`, `bmu_minmax_seq`, `bmu_ext_addr_seq` |
| Back-to-back and idle recovery | `bmu_pipeline_seq`, random `valid` distribution, `bmu_reset_seq` |

---

## 5. Checking Strategy

Implemented in `env/bmu_scoreboard.sv`; the monitor (`bmu_monitor`) feeds it.

1. **Input.** The monitor publishes one `bmu_seq_item` per clock cycle after the first reset release, including idle cycles. Each item holds the inputs captured on edge T (`rst_n`, `valid`, `op`, `rs1`, `rs2`) and the outputs sampled on edge T+1 (`valid_o`, `rd`). `rst_n` in the item is `0` if reset was active on edge T or T+1.
2. **Golden predictor.** `predict(op, rs1, rs2)` is written from the specification only. It covers all 22 operations and NOP, returns 0 for any other value, and uses helper functions for CLZ and CTZ (both return 32 for zero).
3. **Expected values, per item:**
   - `rst_n = 0`: expect `valid_o = 0` and `rd = 0`. The held value is cleared.
   - `valid = 1`: expect `valid_o = 1` and `rd = predict(op, rs1, rs2)`. The held value becomes that result.
   - `valid = 0`: expect `valid_o = 0` and `rd = held value` (hold rule, spec section 3).
4. **Comparison.** `valid_o` and `rd` are compared with `===` and `!==`, so X or Z values count as mismatches. Both must match for the cycle to pass.
5. **Error reporting.** A mismatch calls `uvm_error` with the failure kind, op name, `rs1`, `rs2`, `valid_i`, and the expected and actual `valid_o` and `rd`. The kind is the op name for valid cycles, `HOLD` for idle cycles, and `RESET` for reset cycles. At most 5 errors per kind are printed; every failure is counted.
6. **Report.** `report_phase` prints the number of cycles checked, passed and failed, and the failures per kind. If no cycle was checked, it issues an error. The base test reports FAILED if any error was raised.
7. **Sanity test.** `bmu_sanity_test` also has its own cycle-by-cycle checker. The scoreboard is part of the same environment, so both run.

---

## 6. Coverage Matrix

Covergroups are in `env/bmu_coverage.sv`. Names below are the coverpoints and crosses in the code.

| Feature / corner case | Covergroup . coverpoint or cross | Bins | Sequences |
|---|---|---|---|
| 22 operations + NOP | `cg_op.cp_op` | 23 (`ops[]`) | `bmu_corner_seq`, `bmu_pipeline_seq`, `bmu_random_seq` |
| Shift amount 0–31 × ROL, ROR, BSET, BCLR, BINV, BEXT | `cg_shamt.x_shamt_op` (`cp_shamt` × `cp_shop`) | 32 × 6 | `bmu_shamt_sweep_seq` |
| rs1 corner values × all operations | `cg_corner.x_rs1_op` (`cp_rs1c` × `cp_op_all`) | 11 × 23 | `bmu_corner_seq`, `bmu_count_seq`, `bmu_minmax_seq`, `bmu_ext_addr_seq` |
| rs2 corner values × operations that read rs2 | `cg_corner.x_rs2_op` (`cp_rs2c` × `cp_op_rs2`) | 11 × 16 | `bmu_corner_seq`, `bmu_minmax_seq` |
| Signs of rs1 and rs2 for MIN, MAX, MINU, MAXU | `cg_sign.x_signs` (`cp_minmax` × `cp_s1` × `cp_s2`) | 4 × 2 × 2 = 16 | `bmu_minmax_seq`, `bmu_random_seq` |
| Equal and different operands for MIN, MAX, MINU, MAXU | `cg_sign.x_eq` (`cp_minmax` × `cp_eq`) | 4 × 2 = 8 | `bmu_minmax_seq` (equal operands), `bmu_random_seq` |
| Back-to-back valid | `cg_pipe.cp_trans` (`back_to_back`) | 1 | `bmu_corner_seq`, `bmu_pipeline_seq` |
| Valid followed by idle | `cg_pipe.cp_trans` (`valid_to_idle`) | 1 | `bmu_pipeline_seq` |
| Idle followed by valid | `cg_pipe.cp_trans` (`idle_to_valid`) | 1 | `bmu_pipeline_seq` |
| Idle followed by idle | `cg_pipe.cp_trans` (`idle_idle`) | 1 | `bmu_pipeline_seq`, `bmu_random_seq` |
| Idle gap between valids: 0, 1, 2–4, 5–19, 20+ | `cg_pipe.cp_gap` (`b2b`, `gap_1`, `gap_2_4`, `gap_5_19`, `gap_long`) | 5 | `bmu_pipeline_seq` |
| Idle run length: 1, 2–19, 20+ | `cg_pipe.cp_idle` (`idle_1`, `idle_2_19`, `idle_long`) | 3 | `bmu_pipeline_seq` |
| Reset asserted / released | `cg_reset.cp_rst` (`in_reset`, `running`) | 2 | `bmu_reset_seq` |
| `valid_i` high during reset | `cg_reset.x_rst_valid` (`cp_rst` × `cp_rst_valid`) | 2 × 2 | `bmu_reset_seq` |

**Measured result:** the last run measured 777 of 777 bins, with all six covergroups at 100%, before `cg_sign` was extended. Code coverage of `top_tb` from that run: score 96.59%, line 95.77%, toggle 95.12%.

**Pending:** `cg_sign` now has 34 bins (was 14), so the total is 797 bins (777 + 20). The new bins (MINU and MAXU in `x_signs`, and `x_eq`) have not been run yet, so no percentage is claimed for them.

**Not measured by any coverpoint** (listed so they are not assumed covered): `rs2[31:5]` garbage on rotate and single-bit ops; garbage in the upper bits of SEXT_B / SEXT_H inputs; SHxADD overflow as a separate bin; signed-vs-unsigned disagreement as a relation (only the individual corner values are binned); idle cycles with garbage operands; and the value of `rd_o` after reset (the scoreboard checks it, but no covergroup does).
