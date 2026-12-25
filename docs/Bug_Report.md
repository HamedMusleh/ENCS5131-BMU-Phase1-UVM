# BMU Phase 1 - Bug Report

Found with `bmu_sanity_test` and `bmu_regression_test` (seed 1).
Regression: 7652 cycles checked, 6706 passed, 946 failed.

| # | Area | Failures in regression |
|---|---|:-:|
| 1 | Pipeline output stage (rd_o hold) | 273 |
| 2 | BMU_SH3ADD | 226 |
| 3 | BMU_CLZ (zero input) | 19 |
| 4 | BMU_CTZ (only bit 31 set) | 19 |
| 5 | BMU_SEXT_B | 51 |
| 6 | BMU_MIN | 230 |
| 7 | BMU_BCLR (bit index 31) | 58 |
| 8 | BMU_BEXT (bit index 16..31) | 70 |

### Bug Report #1
- **Operation / Area:** Pipeline output stage (rd_o hold)
- **Failing File & Line:** rtl/bmu_top.sv, line 97
- **Description:** rd_o is cleared to 0 when valid_i = 0 instead of holding its previous value (spec sections 2.1 and 3).
- **Trigger Condition:** op=BMU_REV8, rs1=0x12345678, rs2=0x00000000, followed by one idle cycle (valid_i=0)
- **Expected Output:** rd_o = 0x78563412
- **Actual DUT Output:** rd_o = 0x00000000 (bmu_sanity_test, cycle 11)
- **Recommended RTL Fix:** Remove the else branch that assigns rd_o <= 32'h0, so rd_o is written only when valid_i = 1.

### Bug Report #2
- **Operation / Area:** BMU_SH3ADD
- **Failing File & Line:** rtl/bmu_address_adder.sv, line 26
- **Description:** rs1 is shifted left by 2 instead of 3 (spec section 5.1).
- **Trigger Condition:** op=BMU_SH3ADD, rs1=0x00000001, rs2=0x00000000
- **Expected Output:** rd_o = 0x00000008
- **Actual DUT Output:** rd_o = 0x00000004
- **Recommended RTL Fix:** shifted_rs1 = {rs1_i[28:0], 3'b000};

### Bug Report #3
- **Operation / Area:** BMU_CLZ (zero input)
- **Failing File & Line:** rtl/bmu_bit_counter.sv, line 21
- **Description:** The default count is 0, so CLZ of zero returns 0 instead of 32 (spec section 5.2).
- **Trigger Condition:** op=BMU_CLZ, rs1=0x00000000, rs2=0x00000000
- **Expected Output:** rd_o = 0x00000020
- **Actual DUT Output:** rd_o = 0x00000000
- **Recommended RTL Fix:** Initialise clz_count = 6'd32.

### Bug Report #4
- **Operation / Area:** BMU_CTZ (only bit 31 set)
- **Failing File & Line:** rtl/bmu_bit_counter.sv, line 33
- **Description:** The loop stops at bit 30, so bit 31 is never examined (spec section 5.2).
- **Trigger Condition:** op=BMU_CTZ, rs1=0x80000000, rs2=0x00000000
- **Expected Output:** rd_o = 0x0000001f
- **Actual DUT Output:** rd_o = 0x00000020
- **Recommended RTL Fix:** Change the loop condition from i < 31 to i < 32.

### Bug Report #5
- **Operation / Area:** BMU_SEXT_B
- **Failing File & Line:** rtl/bmu_bitwise_permute.sv, line 36
- **Description:** Bit 6 is used as the sign bit instead of bit 7 (spec section 5.2).
- **Trigger Condition:** op=BMU_SEXT_B, rs1=0xaaaaaaaa, rs2=0x00000000
- **Expected Output:** rd_o = 0xffffffaa
- **Actual DUT Output:** rd_o = 0x000000aa
- **Recommended RTL Fix:** result_o = {{24{rs1_i[7]}}, rs1_i[7:0]};

### Bug Report #6
- **Operation / Area:** BMU_MIN
- **Failing File & Line:** rtl/bmu_address_adder.sv, line 44
- **Description:** The selection is inverted, so MIN returns the larger signed operand (spec section 5.3).
- **Trigger Condition:** op=BMU_MIN, rs1=0x00000000, rs2=0x00000001
- **Expected Output:** rd_o = 0x00000000
- **Actual DUT Output:** rd_o = 0x00000001
- **Recommended RTL Fix:** result_o = signed_less ? rs1_i : rs2_i;

### Bug Report #7
- **Operation / Area:** BMU_BCLR (bit index 31)
- **Failing File & Line:** rtl/bmu_bitwise_permute.sv, line 21
- **Description:** For index 31 the mask is 0x00000001, so bit 0 is cleared instead of bit 31 (spec section 5.5).
- **Trigger Condition:** op=BMU_BCLR, rs1=0x00000001, rs2=0x000000ff (index 31)
- **Expected Output:** rd_o = 0x00000001
- **Actual DUT Output:** rd_o = 0x00000000
- **Recommended RTL Fix:** assign bclr_bit_mask = 32'h1 << rs2_i[4:0];

### Bug Report #8
- **Operation / Area:** BMU_BEXT (bit index 16..31)
- **Failing File & Line:** rtl/bmu_barrel_shifter.sv, line 28
- **Description:** Only rs2[3:0] is used as the bit index, so indexes 16..31 read bits 0..15 (spec section 5.5).
- **Trigger Condition:** op=BMU_BEXT, rs1=0x000000ff, rs2=0x55555555 (index 21)
- **Expected Output:** rd_o = 0x00000000
- **Actual DUT Output:** rd_o = 0x00000001
- **Recommended RTL Fix:** assign shamt_bext = rs2_i[4:0];
