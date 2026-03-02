# UVM PWM Testbench — APB + Shadow Registers

A **comprehensive UVM 1.2** testbench for a PWM peripheral with **APB slave interface**,
**shadow registers**, and **functional verification**.
Targets **Questa Intel FPGA Starter Edition (FSE)** / QuestaSim.

---

## 📚 Educational Purpose

This testbench demonstrates **UVM best practices** for hardware verification:

- ✅ **Architectural clarity**: Agent → Environment → Test hierarchy
- ✅ **Reusable components**: Decoupled Driver, Monitor, Scoreboard
- ✅ **Protocol expertise**: APB 2-phase handshake with timing details
- ✅ **Comprehensive testing**: Basic tests + corner cases + error handling
- ✅ **Functional coverage**: Covergroup definitions for completeness metrics
- ✅ **Detailed documentation**: Every class explains its purpose and UVM concepts

---

## Register Map

| Addr  | Name     | Access | Description |
|-------|----------|--------|-------------|
| `0x0` | `PERIOD` | R/W    | Shadow period value. Active counter wraps at `PERIOD + 1` clocks. |
| `0x4` | `DUTY`   | R/W    | Shadow duty value. Output is high while `counter < DUTY`. |
| `0x8` | `CTRL`   | R/W    | `[0]` ENABLE — run/stop. `[1]` UPDATE — atomically latch shadows into active registers (self-clearing, always reads 0). |
| `0xC` | `STATUS` | RO     | `[0]` current `pwm_out` level. |

### Shadow Register Model (Key Concept)

Writes to `PERIOD` and `DUTY` **only update shadow copies**, allowing the host
to stage a new configuration. Writing `CTRL[UPDATE]=1` **atomically latches**
both shadows into the active registers on the same clock edge.

```
User writes PERIOD → period_shadow (active unchanged)
User writes DUTY   → duty_shadow   (active unchanged)
User writes CTRL[1]→ period_active = period_shadow
                    duty_active   = duty_shadow
                    (atomic, prevents waveform glitches)
```

---

## Project Structure

```
.
├── Makefile              ← Build targets: compile, sim, gui, clean
├── modelsim.ini          ← QuestaSim configuration
├── rtl/
│   └── pwm.sv            ← DUT: APB PWM with shadow registers + logic
│
└── tb/                   ← Complete UVM testbench
    ├── pwm_if.sv         ← Virtual interface (clocking blocks, modports)
    ├── pwm_pkg.sv        ← UVM package (constants, typedefs, includes)
    │
    ├── pwm_seq_item.sv   ← Sequence item (APB transaction)
    ├── pwm_sequence.sv   ← Sequences: write, read, config, random
    ├── pwm_driver.sv     ← APB BFM (SETUP → ACCESS → IDLE protocol)
    ├── pwm_monitor.sv    ← Passive observer (captures all transactions)
    ├── pwm_scoreboard.sv ← Register reference model + verification
    ├── pwm_coverage.sv   ← Functional coverage (NEW)
    │
    ├── pwm_agent.sv      ← Agent (driver + monitor + sequencer)
    ├── pwm_env.sv        ← Environment (agent + scoreboard)
    │
    ├── pwm_test.sv       ← Base test (config + observation + random)
    ├── pwm_test_corner_cases.sv     ← Corner case tests (NEW)
    ├── pwm_test_error_handling.sv   ← Error handling tests (NEW)
    │
    └── tb_top.sv         ← Testbench top-level module
```

---

## Tests Included

### 1. `pwm_test` (Base Test)

Three-phase verification:

- **Phase 1 – Configuration & Readback**  
  Write `PERIOD=99`, `DUTY=50`, `CTRL=0x3` (ENABLE+UPDATE).  
  Read back all registers; scoreboard verifies values.

- **Phase 2 – Running Observation**  
  Poll `STATUS` while PWM is running, then disable and verify shutdown.

- **Phase 3 – Random Stress**  
  40 randomized APB transactions; scoreboard checks every readback.

### 2. `pwm_test_corner_cases` (NEW — 5 Test Cases)

| Test | Scenario | Expected Behavior |
|------|----------|-------------------|
| Min values | PERIOD=0, DUTY=0 | 1-cycle waveform, PWM off |
| Max values | PERIOD=0xFFFF...., DUTY=0xFFFF.... | Very long periods, PWM on |
| DUTY > PERIOD | DUTY=100, PERIOD=10 | PWM always on (saturation) |
| Rapid changes | Quick config updates | No glitches, atomic updates |
| State transitions | Enable → disable → enable | Proper reset and restart |

### 3. `pwm_test_error_handling` (NEW — 5 Error Scenarios)

| Test | Scenario | Expected Behavior |
|------|----------|-------------------|
| Write to STATUS | Try to write read-only reg | DUT ignores (no error) |
| UPDATE self-clear | Check UPDATE bit behavior | UPDATE=1 reads back as 0 |
| DUTY > PERIOD | Saturation handling | PWM stays on (no wraparound) |
| Rapid enable/disable | Cycle power repeatedly | No hangs, clean transitions |
| Config while running | Update shadow during active | Atomic, no glitches |

---

## 🎓 Key UVM Concepts (By Component)

### Sequence Item (`pwm_seq_item.sv`)
- **Purpose**: Encapsulates one APB transaction
- **Concepts**: UVM factory, field automation (`uvm_field_*`)
- **Key learning**: `randomize()`, constraints, type_id::create()

### Sequences (`pwm_sequence.sv`)
- **Purpose**: Generate stimulus patterns
- **Concepts**: `start_item()` / `finish_item()`, sequencer, stimulus generation
- **Key learning**: How sequences drive transactions through driver

### Driver (`pwm_driver.sv`)
- **Purpose**: Convert transactions → hardware signals
- **Concepts**: Non-blocking assignments, protocol timing, APB 2-phase
- **Key learning**: Accurate protocol implementation, BFM design

### Monitor (`pwm_monitor.sv`)
- **Purpose**: Capture signals → transactions
- **Concepts**: Analysis port, passive observation, decoupling
- **Key learning**: How to decouple verification logic from protocol

### Scoreboard (`pwm_scoreboard.sv`)
- **Purpose**: Verify correctness
- **Concepts**: Reference model, write() callback, PASS/FAIL tracking
- **Key learning**: How to implement property-based verification

### Coverage (`pwm_coverage.sv`)
- **Purpose**: Measure test completeness
- **Concepts**: Covergroup, coverpoints, cross coverage
- **Key learning**: How to ensure all scenarios are exercised

### Agent (`pwm_agent.sv`)
- **Purpose**: Package driver + monitor + sequencer
- **Concepts**: Active vs. passive mode, hierarchical design
- **Key learning**: Component reusability, pluggable architectures

### Environment (`pwm_env.sv`)
- **Purpose**: Assemble agent + scoreboard
- **Concepts**: Component hierarchy, connect phase
- **Key learning**: Testbench architecture layers

### Tests (`pwm_test*.sv`)
- **Purpose**: Define verification scenarios
- **Concepts**: Phase objections, stimulus control, test classes
- **Key learning**: Different ways to structure test logic

---

## Protocol Details: APB 2-Phase Handshake

```
Clock:     ✓        ✓        ✓        ✓
           │        │        │        │
Signal:    ├────────┼────────┼────────┤
           │ SETUP  │ ACCESS │        │
           │        │        │        │
PSEL:      ├─────1──┤─────1──┤─────0──┤
PENABLE:   ├─────0──┤─────1──┤─────0──┤
PADDR:     ├─addr───┤        │        │  (stable during transaction)
PWDATA:    ├─wdata──┤        │        │  (only for WRITE)
PRDATA:    │        ├─rdata──┤        │  (combinational, only READ)
           │        │        │        │
Phase:     SETUP    ACCESS   IDLE     (next trans)
```

**Key points:**
- SETUP lasts 1 clock with PENABLE=0
- ACCESS lasts 1 clock with PENABLE=1
- PRDATA is **combinational** (stable by end of ACCESS)
- Total: 3 clocks per transaction (compatible with zero-wait slaves)

---

## Requirements

- **Questa Intel FPGA Starter Edition** (tested with 2025.1)
  - Default: `/home/martin/altera_pro/25.1.1/questa_fse`
- License file: `LR-290541_License.dat` (fixed-node, via `SALT_LICENSE_SERVER`)

> **⚠️ Note — FSE Limitations:**  
> Questa FSE does not include the `svverification` licence for `randomize()`.  
> This testbench uses `$urandom_range()` + manual field assignment instead.
> This is **fully functional** for verification without licensing overhead.

---

## Usage

```bash
# Compile + simulate (CLI, UVM report printed to console)
make

# Compile only
make compile

# Compile + open waveform GUI (vsim -gui)
make gui

# Run specific test
make sim SIM_FLAGS='+UVM_TESTNAME=pwm_test_corner_cases'

# Run with more verbose logging
make sim SIM_FLAGS='+UVM_VERBOSITY=UVM_HIGH'

# Clean all generated files
make clean
```

### Override Test at Runtime

```bash
# Run corner cases test
make sim SIM_FLAGS='+UVM_TESTNAME=pwm_test_corner_cases +UVM_VERBOSITY=UVM_MEDIUM'

# Run error handling test
make sim SIM_FLAGS='+UVM_TESTNAME=pwm_test_error_handling'
```

---

## Expected Output

### Base Test (`pwm_test`)

```
UVM_INFO @ 0 ns [uvm_test_top] Running test pwm_test...
UVM_INFO @ ... [TEST] === Phase 1: PWM configuration & readback ===
UVM_INFO @ ... [CFG_SEQ] PERIOD readback = 0x00000063 (expect 0x00000063)
UVM_INFO @ ... [CFG_SEQ] DUTY   readback = 0x00000032 (expect 0x00000032)
UVM_INFO @ ... [CFG_SEQ] CTRL   readback = 0x00000001 (expect 0x00000001)
UVM_INFO @ ... [CFG_SEQ] STATUS readback = 0x00000001
UVM_INFO @ ... [TEST] === Phase 2: Running observation ===
UVM_INFO @ ... [TEST] === Phase 3: Random APB stress ===
...
UVM_INFO @ ... [SB] ==============================
                      PWM Scoreboard Summary
                      PASS : 127
                      FAIL : 0
                      ==============================
UVM_INFO @ ... [SB] *** TEST PASSED ***
```

### Corner Cases Test

```
UVM_INFO @ ... [TEST] === Corner Case 1: Minimum values (0, 0) ===
UVM_INFO @ ... [TEST] === Corner Case 2: Maximum values (large, large) ===
UVM_INFO @ ... [TEST] === Corner Case 3: DUTY > PERIOD ===
UVM_INFO @ ... [TEST] === Corner Case 4: Rapid configuration changes ===
UVM_INFO @ ... [TEST] === Corner Case 5: PWM state transitions ===
```

### Error Handling Test

```
UVM_INFO @ ... [TEST] === Error Test 1: Write to read-only STATUS ===
UVM_INFO @ ... [TEST] Write to STATUS completed (DUT ignored)
UVM_INFO @ ... [TEST] === Error Test 2: Multiple rapid UPDATEs ===
UVM_INFO @ ... [TEST] UPDATE bit correctly self-clears
UVM_INFO @ ... [TEST] === Error Test 3: DUTY > PERIOD edge case ===
...
```

---

## Waveform Analysis (GUI Mode)

When running `make gui`, a waveform window opens. Useful signals to observe:

```
dut_if.clk_i              ← Master clock
dut_if.rst_ni             ← Active-low reset
dut_if.psel_i             ← APB PSEL
dut_if.penable_i          ← APB PENABLE
dut_if.pwrite_i           ← Read/write
dut_if.paddr_i[3:0]       ← Register address
dut_if.pwdata_i[31:0]     ← Write data
dut_if.prdata_o[31:0]     ← Read data (combinational!)
dut_if.pwm_o              ← PWM output (KEY SIGNAL)

dut.period_active         ← Counter limit (internal)
dut.duty_active           ← Duty threshold
dut.counter               ← Running counter
dut.ctrl_enable           ← PWM enabled
```

Trigger on `pwm_o` transitions to see waveform changes.

---

## Extending the Testbench

### Add a New Test

1. Create `pwm_test_your_case.sv`:
   ```systemverilog
   class pwm_test_your_case extends uvm_test;
       `uvm_component_utils(pwm_test_your_case)
       ...
       task run_phase(uvm_phase phase);
           // Your test logic
       endtask
   endclass
   ```

2. Add to `pwm_pkg.sv`:
   ```systemverilog
   `include "pwm_test_your_case.sv"
   ```

3. Run:
   ```bash
   make sim SIM_FLAGS='+UVM_TESTNAME=pwm_test_your_case'
   ```

### Add Coverage Points

Edit `pwm_coverage.sv` to add new covergroups:

```systemverilog
covergroup cg_my_scenario @(cov_clk.posedge);
    my_point: coverpoint my_signal {
        bins low  = {[0:100]};
        bins high = {[101:$]};
    }
endcovergroup
```

### Modify Sequences

Edit `pwm_sequence.sv` to create new stimulus patterns:

```systemverilog
class pwm_seq_my_pattern extends uvm_sequence #(pwm_seq_item);
    task body();
        // Your pattern
    endtask
endclass
```

---

## Common Issues & Solutions

| Issue | Cause | Solution |
|-------|-------|----------|
| `UVM_ERROR: undefined class pwm_test_corner_cases` | Not included in pkg | Add to `pwm_pkg.sv` |
| `PRDATA always 0` | Monitor read timing | Check `#1` delay in driver |
| Test hangs | Missing phase objections | Check `raise/drop_objection()` |
| Scoreboard FAIL | Reference model mismatch | Review register logic in DUT |
| Coverage at 0% | No transactions captured | Check monitor connection |

---

## Files Created/Modified in This Release

✨ **New:**
- `tb/pwm_coverage.sv` — Functional coverage definition
- `tb/pwm_test_corner_cases.sv` — 5 corner case tests
- `tb/pwm_test_error_handling.sv` — 5 error handling tests

📝 **Enhanced:**
- `tb/pwm_seq_item.sv` — Added detailed documentation
- `tb/pwm_driver.sv` — Explained APB timing in comments
- `tb/pwm_monitor.sv` — Clarified analysis port mechanism
- `tb/pwm_agent.sv` — Documented active vs. passive modes
- `tb/pwm_scoreboard.sv` — Reference model explanation
- `tb/pwm_pkg.sv` — Compilation order notes
- `README.md` — This comprehensive guide

---

## References

- **UVM 1.2 Standard**: [UVM Methodology](https://accellera.org/activities/working-groups/systemverilog)
- **APB Protocol**: ARM AMBA APB v2.0 Specification
- **SystemVerilog**: IEEE 1800-2017
- **Questa Docs**: [Online Manuals](https://www.intel.com/content/www/us/en/programmable/support/support-resources/documentation.html)

---

**Last Updated**: March 2, 2026  
**Target Tool**: Questa Intel FPGA FSE 2025.1  
**UVM Version**: 1.2  
**SystemVerilog**: 2017 (IEEE 1800)
