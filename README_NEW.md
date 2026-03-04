# PWM Testbench — cocotb Migration

A **comprehensive testbench** for a PWM peripheral with **APB slave interface**,
**shadow registers**, and **functional verification**.

> **This project has been migrated from UVM/SystemVerilog to cocotb/Verilog.**  
> For detailed migration documentation, see [`README_COCOTB.md`](README_COCOTB.md).

---

## ⚡ Quick Start

### 1. Verify Installation

```bash
python3 verify_setup.py
```

### 2. Install Dependencies (if needed)

```bash
make install-deps
```

### 3. Run Simulation

```bash
make sim
```

Expected output:
```
═══════════════════════════════════════════════════════════════════════
PWM Testbench - cocotb Simulation
═══════════════════════════════════════════════════════════════════════
Simulator:    icarus
Test Module:  pwm_test.py
...
✓ ALL TESTS PASSED
═══════════════════════════════════════════════════════════════════════
```

---

## 📋 Register Map

| Addr  | Name     | Access | Description |
|-------|----------|--------|-------------|
| `0x0` | `PERIOD` | R/W    | PWM period (shadow register) |
| `0x4` | `DUTY`   | R/W    | PWM duty cycle (shadow register) |
| `0x8` | `CTRL`   | R/W    | Control: `[0]`=ENABLE, `[1]`=UPDATE (atomic latch) |
| `0xC` | `STATUS` | RO     | Status: `[0]`=PWM_OUT (read-only) |

### Shadow Register Model

- Writes to `PERIOD`/`DUTY` only update **shadow registers**
- Writing `CTRL[UPDATE]=1` **atomically latches** shadows → active registers
- Result: No PWM glitches during configuration changes

---

## 🧪 Test Phases

### Phase 1: Configuration & Readback
- Write `PERIOD=99`, `DUTY=50`, `CTRL=0x3` (ENABLE + UPDATE)
- Read all registers and verify values
- ✓ Expected: All values match

### Phase 2: Running Observation
- Poll `STATUS` while PWM is running (5 samples)
- Disable PWM with `CTRL=0x0`
- Verify `PWM_OUT=0` after disable
- ✓ Expected: Clean shutdown

### Phase 3: Random Stress
- 40 randomized APB transactions
- Verify register consistency
- ✓ Expected: No data corruption

---

## 🏗️ Project Structure

```
.
├── Makefile              ← Build targets: sim, compile, clean
├── verify_setup.py       ← Check dependencies
├── README_COCOTB.md      ← Migration details
│
├── rtl/
│   ├── pwm.v             ← DUT: PWM controller (Verilog)
│   └── pwm.sv            ← Original SystemVerilog (deprecated)
│
└── tb/
    ├── pwm_test.py       ← Main testbench (Python/cocotb)
    ├── tb_top.v          ← Top-level wrapper (Verilog)
    ├── cocotbfile.py     ← cocotb config
    └── [legacy UVM files - deprecated]

sim_build/               ← Build artifacts (auto-generated)
```

---

## 🔧 Supported Simulators

| Simulator | Status | Installation |
|-----------|--------|--------------|
| **icarus** | ✓ Default | `apt install iverilog` |
| **questa** | ✓ Supported | Part of Altera/Intel |
| **xsim** | ✓ Supported | Part of Vivado |
| **vcs** | ✓ Supported | Synopsys |

Use with: `make SIM=questa sim`

---

## 📚 Documentation

- **[README_COCOTB.md](README_COCOTB.md)** – Full migration guide & technical details
- **[cocotb Documentation](https://docs.cocotb.org/)** – Official cocotb docs
- **[Verilog Reference](https://1364.verilog.org/)** – Verilog language standard

---

## 📊 UVM → cocotb Comparison

| Feature | UVM | cocotb |
|---------|-----|--------|
| **Files** | 10+ SV files | 1 Python file |
| **Framework overhead** | High (OOP + UVM) | Low (async/await) |
| **Simulator dependency** | Simulator-specific | Universal (VPI/FLI) |
| **Python access** | Limited | Full Python ecosystem |
| **Debugging** | Waveform analysis | Python debugger + logs |
| **Learning curve** | Steep | Moderate |

---

## 🎯 What Changed

✅ **RTL**: SystemVerilog → Verilog (compatible with any simulator)  
✅ **Testbench**: 10 UVM files → 1 Python file (easier to understand)  
✅ **Build system**: Questa-specific → simulator-agnostic cocotb  
✅ **Documentation**: Updated for cocotb workflow  

⚠️ **Deprecated**: All original UVM files (pwm_if.sv, pwm_pkg.sv, etc.)

---

## 🚀 Next Steps

1. **Run the testbench**: `make sim`
2. **Review the code**: Check [`tb/pwm_test.py`](tb/pwm_test.py)
3. **Extend it**: Add more test cases in Python
4. **Integrate with CI/CD**: Use cocotb with GitHub Actions, Jenkins, etc.

---

## License

Educational reference for hardware verification best practices.

---

**Questions?** See [README_COCOTB.md](README_COCOTB.md) for detailed information.
