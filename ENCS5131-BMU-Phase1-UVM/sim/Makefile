# ============================================================================
# BMU Phase 1 - VCS / Verdi run script
#
#   make compile                      compile with coverage enabled
#   make run  TEST=bmu_sanity_test    run one test   (log: logs/<TEST>.log)
#   make regress                      run every test (merged coverage)
#   make cov                          text/HTML coverage report (urg)
#   make verdi_cov                    open coverage in Verdi
#   make waves TEST=...               open waveforms in Verdi
#   make clean
#
#   Extra options:  SEED=<n>  NUM_TXN=<n>  VERB=UVM_MEDIUM
# ============================================================================

TEST    ?= bmu_sanity_test
SEED    ?= 1
VERB    ?= UVM_LOW
NUM_TXN ?= 2000

TESTS = bmu_sanity_test bmu_corner_test bmu_shamt_test bmu_count_test \
        bmu_minmax_test bmu_ext_addr_test bmu_pipeline_test bmu_reset_test \
        bmu_random_test bmu_regression_test

COV_TYPES = line+cond+fsm+tgl+branch

VCS_OPTS = -full64 -sverilog -ntb_opts uvm-1.2 -timescale=1ns/1ps \
           +vcs+flush+all -kdb -lca -debug_access+all -reportstats \
           +define+DUMP_FSDB \
           -cm $(COV_TYPES) -cm_dir simv.vdb \
           -f files.f -top top_tb -o simv -l logs/compile.log

SIM_OPTS = +UVM_TESTNAME=$(TEST) +UVM_VERBOSITY=$(VERB) \
           +ntb_random_seed=$(SEED) +BMU_NUM_TXN=$(NUM_TXN) \
           -cm $(COV_TYPES) -cm_dir simv.vdb -cm_name $(TEST)_$(SEED)

.PHONY: all compile run regress cov verdi_cov waves clean

all: compile run

logs:
	mkdir -p logs

compile: logs
	vcs $(VCS_OPTS)

run: logs
	./simv $(SIM_OPTS) -l logs/$(TEST).log

regress: compile
	@for t in $(TESTS); do \
	  echo "=== $$t ==="; \
	  ./simv +UVM_TESTNAME=$$t +UVM_VERBOSITY=$(VERB) +ntb_random_seed=$(SEED) \
	         +BMU_NUM_TXN=$(NUM_TXN) -cm $(COV_TYPES) -cm_dir simv.vdb \
	         -cm_name $${t}_$(SEED) -l logs/$$t.log > /dev/null; \
	  grep -E "TEST (PASSED|FAILED)|UVM_ERROR :|UVM_FATAL :" logs/$$t.log; \
	done

cov:
	urg -dir simv.vdb -format both -report cov_report
	@echo "Report: cov_report/dashboard.txt and cov_report/dashboard.html"

verdi_cov:
	verdi -cov -covdir simv.vdb &

waves:
	verdi -ssf bmu.fsdb -f files.f &

clean:
	rm -rf simv simv.daidir simv.vdb csrc logs cov_report *.fsdb \
	       ucli.key vc_hdrs.h novas* verdiLog DVEfiles *.key
