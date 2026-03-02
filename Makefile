# =============================================================================
# Minimal UVM Testbench - QuestaSim/Questa FSE Makefile
#
# Usage:
#   make          → compile + simulate (CLI mode)
#   make sim      → same as above
#   make gui      → compile + open waveform GUI
#   make compile  → compile only
#   make clean    → remove generated artefacts
# =============================================================================

# --- License ------------------------------------------------------------------
export LM_LICENSE_FILE    := /home/martin/altera_pro/25.1.1/LR-290541_License.dat
export SALT_LICENSE_SERVER := /home/martin/altera_pro/25.1.1/LR-290541_License.dat

# --- Tool paths ---------------------------------------------------------------
QUESTA_HOME := /home/martin/altera_pro/25.1.1/questa_fse
QUESTA_BIN  := $(QUESTA_HOME)/bin

VLIB  := $(QUESTA_BIN)/vlib
VMAP  := $(QUESTA_BIN)/vmap
VLOG  := $(QUESTA_BIN)/vlog
VSIM  := $(QUESTA_BIN)/vsim

# --- UVM 1.2 paths ------------------------------------------------------------
UVM_HOME := $(QUESTA_HOME)/verilog_src/uvm-1.2/src
UVM_DPI  := $(QUESTA_HOME)/uvm-1.2/linux_x86_64/uvm_dpi

# --- Project layout -----------------------------------------------------------
RTL_DIR := rtl
TB_DIR  := tb
WORK    := work

# --- Source lists -------------------------------------------------------------
RTL_SRCS := $(RTL_DIR)/pwm.sv

PKG_SRCS := $(TB_DIR)/pwm_pkg.sv

TB_SRCS  := $(TB_DIR)/pwm_if.sv   \
             $(TB_DIR)/tb_top.sv

# --- Compile flags ------------------------------------------------------------
VLOG_FLAGS := \
    -sv                          \
    -timescale 1ns/1ps           \
    +incdir+$(UVM_HOME)          \
    +incdir+$(TB_DIR)            \
    -suppress 2181               \
    -suppress 2583

# --- Simulation flags (CLI) ---------------------------------------------------
SIM_FLAGS := \
    -c                           \
    -sv_lib $(UVM_DPI)           \
    +UVM_TESTNAME=pwm_test       \
    +UVM_VERBOSITY=UVM_LOW       \
    -do "run -all; quit -f"

# --- Simulation flags (GUI) ---------------------------------------------------
GUI_FLAGS := \
    -gui                         \
    -sv_lib $(UVM_DPI)           \
    +UVM_TESTNAME=pwm_test       \
    +UVM_VERBOSITY=UVM_MEDIUM

# =============================================================================
.PHONY: all compile sim gui clean help

all: sim

# -----------------------------------------------------------------------------
# Create work library (only once)
# -----------------------------------------------------------------------------
$(WORK)/_info:
	$(VLIB) $(WORK)
	$(VMAP) work $(WORK)

# -----------------------------------------------------------------------------
# Compile: UVM package → RTL → Testbench
# -----------------------------------------------------------------------------
compile: $(WORK)/_info
	$(VLOG) $(VLOG_FLAGS) $(UVM_HOME)/uvm_pkg.sv
	$(VLOG) $(VLOG_FLAGS) $(PKG_SRCS)
	$(VLOG) $(VLOG_FLAGS) $(RTL_SRCS) $(TB_SRCS)

# -----------------------------------------------------------------------------
# Simulate (CLI)
# -----------------------------------------------------------------------------
sim: compile
	$(VSIM) $(SIM_FLAGS) tb_top

# -----------------------------------------------------------------------------
# Simulate (GUI with waveforms)
# -----------------------------------------------------------------------------
gui: compile
	$(VSIM) $(GUI_FLAGS) tb_top

# -----------------------------------------------------------------------------
# Clean generated artefacts
# -----------------------------------------------------------------------------
clean:
	rm -rf $(WORK) transcript vsim.wlf *.log

# -----------------------------------------------------------------------------
# Help
# -----------------------------------------------------------------------------
help:
	@echo ""
	@echo "  Targets:"
	@echo "    all      → compile + run simulation  (default)"
	@echo "    compile  → compile RTL + testbench only"
	@echo "    sim      → compile + simulate in CLI mode"
	@echo "    gui      → compile + simulate with waveform GUI"
	@echo "    clean    → remove work/, transcript, *.wlf, *.log"
	@echo ""
	@echo "  UVM test can be overridden at runtime:"
	@echo "    make sim SIM_FLAGS+='+UVM_TESTNAME=my_test'"
	@echo ""
