# =============================================================================
# cocotb Testbench - Makefile
#
# This Makefile configures and runs the PWM testbench using cocotb.
#
# Usage:
#   make          → compile and run simulation
#   make sim      → same as above
#   make clean    → remove generated artifacts
#   make help     → show this help message
#
# Requirements:
#   - cocotb:        pip install cocotb
#   - Simulator:     icarus (iverilog), questa, xsim, vivado, etc.
# =============================================================================

# === Project Paths ===
RTL_DIR  := rtl
TB_DIR   := tb
WORK_DIR := sim_build

# === Source Files ===
VERILOG_SOURCES := $(RTL_DIR)/pwm.v $(TB_DIR)/tb_top.v
TEST_MODULE     := pwm_test
TOPLEVEL        := tb_top
TOPLEVEL_LANG   := verilog

# === Simulator Configuration ===
# Options: icarus, questa, xsim, vivado, vcs, ius
SIM ?= icarus

# === Export for cocotb ===
export VERILOG_SOURCES TOPLEVEL TOPLEVEL_LANG MODULE SIM

# === Compilation Flags ===
ifeq ($(SIM),icarus)
	export EXTRA_ARGS := -g2009
	COMPILER := iverilog
endif

# === Targets ===
.PHONY: all sim run compile clean help install-deps

all: sim

# Run simulation (primary target)
sim: 
	@mkdir -p $(WORK_DIR)
	@echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
	@echo "PWM Testbench - cocotb Simulation"
	@echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
	@echo "Simulator:    $(SIM)"
	@echo "Test Module:  $(TEST_MODULE).py"
	@echo "Sources:      $(VERILOG_SOURCES)"
	@echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
	@echo ""
	@cd $(TB_DIR) && cocotb-run -m $(TEST_MODULE)

# Alias for sim
run: sim

# Compile only (useful for checking syntax)
compile:
	@mkdir -p $(WORK_DIR)
	@echo "Compiling Verilog files..."
	$(COMPILER) -o $(WORK_DIR)/design.vvp $(VERILOG_SOURCES)
	@echo "✓ Compilation successful"

# Clean all generated files
clean:
	@echo "Cleaning simulation artifacts..."
	@rm -rf $(WORK_DIR)
	@rm -f results.xml
	@rm -f *.vvp
	@rm -f *.vcd
	@find . -type d -name __pycache__ -exec rm -rf {} + 2>/dev/null || true
	@find . -type f -name "*.pyc" -delete 2>/dev/null || true
	@echo "✓ Clean complete"

# Install Python dependencies
install-deps:
	@echo "Installing Python dependencies..."
	pip install cocotb
	pip install cocotb-coverage
	@echo "✓ Dependencies installed"

# Display help
help:
	@echo ""
	@echo "╔════════════════════════════════════════════════════════════════════╗"
	@echo "║             PWM Testbench - cocotb Makefile                        ║"
	@echo "╚════════════════════════════════════════════════════════════════════╝"
	@echo ""
	@echo "TARGETS:"
	@echo "  make sim            - Compile and run simulation (default)"
	@echo "  make run            - Alias for 'sim'"
	@echo "  make compile        - Compile only (check syntax)"
	@echo "  make clean          - Remove generated artifacts"
	@echo "  make install-deps   - Install required Python packages"
	@echo "  make help           - Show this help message"
	@echo ""
	@echo "VARIABLES:"
	@echo "  SIM=icarus          - Choose simulator (icarus, questa, xsim, vcs, ius)"
	@echo "  WORK_DIR=$(WORK_DIR) - Build directory"
	@echo ""
	@echo "EXAMPLES:"
	@echo "  make                - Run with default simulator (icarus)"
	@echo "  make SIM=questa     - Run with Questa simulator"
	@echo "  make clean sim      - Clean and run"
	@echo ""
	@echo "REQUIREMENTS:"
	@echo "  ✓ cocotb:           pip install cocotb"
	@echo "  ✓ Simulator:        iverilog (icarus), questa, xsim, etc."
	@echo "  ✓ Python 3.6+       - Required by cocotb"
	@echo ""

.PHONY: all sim run compile clean install-deps help
