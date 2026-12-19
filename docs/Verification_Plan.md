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

*(Student B)*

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

*(Student B)*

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

*(Student B)*

---

## 6. Coverage Matrix

*(Student B)*
