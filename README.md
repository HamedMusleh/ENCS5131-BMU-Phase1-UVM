# ENCS5131 – BMU Phase 1: UVM Verification

UVM verification environment for the RISC-V 32-bit Bit Manipulation Unit (`bmu_top`).
The specification and assignment are in [`docs/`](docs/).

The RTL in [`rtl/`](rtl/) is the design under test and is **not modified**: this phase is verification only.

## Work split

| Part | Owner | Status |
|---|---|---|
| Interface, sequence item, sequencer, driver, monitor, agent | Student A | done |
| `top_tb`, all sequences, Makefile, sanity check (Task 3) | Student A | done |
| Verification plan: stimulus strategy + interface protocol | Student A | done (`docs/Verification_Plan.md`) |
| Scoreboard + golden model, coverage subscriber | Student B | done |
| `bmu_env` (scoreboard and coverage connected) | Student B | done |
| Verification plan (features, corner cases, coverage matrix), bug report | Student B | done (`docs/Verification_Plan.md`, `docs/Bug_Report.md`) |
| Coverage closure, Verdi report, final report | Both | to do |

## Repository layout

```
rtl/      DUT (unchanged)
tb/       bmu_if.sv, top_tb.sv
agents/   bmu_seq_item, bmu_sequencer, bmu_driver, bmu_monitor, bmu_agent
seq/      all sequences
env/      bmu_env, bmu_scoreboard, bmu_coverage
tests/    bmu_test.sv (base + one test per sequence), bmu_sanity_test.sv
sim/      Makefile, files.f
docs/     specification, assignment, sanity table, verification plan, bug report
```

## Interface contract (for the scoreboard and coverage)

Connect to `env.agent.monitor.monitor_port` (`uvm_analysis_port #(bmu_seq_item)`).

The monitor publishes **one item every clock cycle** after power-on reset, **including idle cycles** (`valid = 0`).
Each item holds:

| Field | Meaning |
|---|---|
| `rst_n` | `0` means the outputs were sampled while reset was active. Expect `valid_o = 0`, `rd = 0` |
| `valid`, `op`, `rs1`, `rs2` | inputs the DUT captured on rising edge **T** |
| `valid_o`, `rd` | outputs sampled on rising edge **T+1** (1-cycle latency) |

So the reference model should do this for every item:

- if `rst_n == 0`: expected `valid_o = 0`, `rd = 0`, and the held value becomes `0`
- else if `valid == 1`: expected `valid_o = 1`, `rd = f(op, rs1, rs2)`, and the held value becomes that result
- else: expected `valid_o = 0`, `rd = held value` (hold rule, spec section 3)

`shamt` is `rs2[4:0]` (`item.shamt()`).

## Timing

- Clock: 100 MHz, rising edges at 10, 20, 30 ns, and so on.
- Reset: `rst_n = 0` from t = 0, released at 25 ns by the driver, the same as `sanity_sequence_expected.txt`.
- Driver: drives one item per cycle through `drv_cb` (2 ns output skew). When the sequencer is empty it drives an idle cycle (`valid_i = 0`).
- Monitor: samples through `mon_cb` with `#1step`, which is the exact value the DUT flops capture.

## Sequences

| Sequence | Purpose |
|---|---|
| `bmu_sanity_seq` | the 10 + 1 sanity transactions (Task 3) |
| `bmu_random_seq` | constrained-random, operand values biased towards corners, about 10% idle (`+BMU_NUM_TXN=<n>`) |
| `bmu_corner_seq` | every op × every pair of 11 corner values (2783 transactions) |
| `bmu_shamt_sweep_seq` | ROL/ROR/BSET/BCLR/BINV/BEXT × shamt 0..31, with garbage in `rs2[31:5]` |
| `bmu_count_seq` | CLZ/CTZ/CPOP: zero, all ones, walking 1/0, thermometer codes |
| `bmu_minmax_seq` | all sign combinations, equal operands, swapped order |
| `bmu_ext_addr_seq` | SEXT_B/H boundaries, SHxADD wrap-around, REV8, ANDN/ORN/XNOR, NOP |
| `bmu_pipeline_seq` | back-to-back, bubbles, long idle (hold), alternating valid/idle |
| `bmu_reset_seq` | reset in the middle of traffic, then recovery |
| `bmu_regression_seq` | all of the above in one run |

## Running (VCS / Verdi)

```sh
cd sim
make compile
make run TEST=bmu_sanity_test
make regress            # all tests, coverage merged in simv.vdb
make cov                # urg report in sim/cov_report/
make verdi_cov          # coverage in Verdi
make waves              # waveforms (bmu.fsdb)
```

Options: `SEED=<n>`, `NUM_TXN=<n>`, `VERB=UVM_MEDIUM`.

## Sanity check (Task 3)

`bmu_sanity_test` compares what the monitor captured with `docs/sanity_sequence_expected.txt`, cycle by cycle, and prints `MATCH` or `MISMATCH` for each of the 11 cycles.

- **Cycles 1–10** must match. A mismatch there means a testbench timing problem.
- **Cycle 11** (idle) expects `rd_o` to hold `0x78563412`. If the DUT clears `rd_o` when `valid_i = 0`, this cycle reports a mismatch. That is a **DUT bug** to put in the bug report, not a testbench problem.
