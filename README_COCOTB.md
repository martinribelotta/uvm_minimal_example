# PWM Controller - cocotb Migration

This repository contains a PWM testbench migrated from UVM/SystemVerilog to cocotb/Verilog.

## Main Changes

### 1. RTL (Pure Verilog)
- SystemVerilog replaced by standard Verilog
- File: rtl/pwm.v
- No generic types, no `logic`, only standard Verilog types

### 2. Testbench (Python + cocotb)
- UVM replaced by cocotb
- Main file: tb/pwm_test.py
- Verilog wrapper: tb/tb_top.v

### 3. Build System
- Makefile updated for cocotb
- Supports simulators: icarus, questa, xsim, vcs, ius
- Dependency installation: make install-deps

## Installation

### Prerequisites

```bash
# Python 3.6 or higher
python3 --version

# Verilog simulator (choose one):
# Option 1: Icarus Verilog (recommended, open-source)
sudo apt install iverilog

# Option 2: Questa/ModelSim
# (comes with Altera/Intel Quartus)
```

### Dependency Installation

```bash
# Install cocotb and coverage tools
make install-deps

# Or manually:
pip install cocotb
pip install cocotb-coverage
```

## Usage

### Run Simulation (Icarus Verilog - default)

```bash
make sim
# or simply:
make
```

### Run with Questa


```bash
make SIM=questa
```

### Compile Only (no simulation)

```bash
make compile
```

### Clean Artifacts

```bash
make clean
```

### Show Help

```bash
make help
```

## Project Structure

```
.
├── rtl/
│   ├── pwm.v              # Pure Verilog RTL
├── tb/
│   ├── pwm_test.py        # Main testbench (cocotb)
│   ├── tb_top.v           # Top-level Verilog wrapper
├── Makefile               # cocotb configuration
├── Makefile.cocotb        # Alternative (optional)
└── sim_build/             # Build directory (generated)
```

## Testbench Description

The testbench implements three phases of testing:

### Phase 1: Configuration & Readback
- Write PERIOD = 99 (100-cycle period)
- Write DUTY = 50 (50% duty cycle)
- Write CTRL = 0x3 (ENABLE=1, UPDATE=1)
- Read back all registers and verify values

### Phase 2: Running Observation
- Read STATUS register several times while PWM is running
- Turn off PWM by writing CTRL = 0x0
- Verify PWM_OUT is 0 after turning off

### Phase 3: Random Stress
- 40 random APB transactions (reads and writes)
- Verify data integrity in each transaction

## Verification

After running `make sim`, you will see output like:

```
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
PWM Testbench - cocotb Simulation
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
Simulator:    icarus
Test Module:  pwm_test.py
Sources:      rtl/pwm.v tb/tb_top.v
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

[PHASE 1] Configuration & Readback
✓ Phase 1 complete

[PHASE 2] Running observation
✓ Phase 2 complete

[PHASE 3] Random APB stress
✓ Phase 3 complete

═══════════════════════════════════════════════════════════════════════
✓ ALL TESTS PASSED
═══════════════════════════════════════════════════════════════════════
```

## UVM vs cocotb Differences

| Aspect      | UVM                        | cocotb                  |
|-------------|----------------------------|-------------------------|
| **Language**| SystemVerilog              | Python                  |
| **Framework**| OOP with UVM base classes | Async/await coroutines  |
| **Sequences**| Classes from `uvm_sequence`| Async Python functions  |
| **Drivers** | `uvm_driver` classes       | Direct signal access    |
| **Monitors**| `uvm_monitor` classes      | Async tasks with triggers|
| **Verification**| UVM scoreboards         | Python assertions/loops |
| **Logs**    | UVM verbosity levels       | Standard Python logging |

## cocotb Advantages

✅ **Simplicity**: Less boilerplate than UVM  
✅ **Python**: Better for analysis and scripting  
✅ **Simulator-agnostic**: Works with multiple simulators  
✅ **Debugging**: Easy debugging in Python  
✅ **Documentation**: Active community and clear docs  

## Next Steps (Optional)

1. **Coverage**: Enable coverage with `cocotb-coverage`
2. **VCD Dumps**: Generate `.vcd` files for waveform analysis
3. **Constrained Random**: Use libraries like `pydantic` for generators
4. **Reusable Agents**: Create reusable Python modules

## Reference

- **cocotb Documentation**: https://docs.cocotb.org
- **Verilog Standard**: https://1364.verilog.org/
- **Supported simulators**: https://docs.cocotb.org/en/stable/simulator_support.html

## License

The files in this migration retain the same license as the original project.
