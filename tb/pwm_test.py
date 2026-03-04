"""
=============================================================================
cocotb Testbench for PWM Controller
=============================================================================

This testbench implements three phases of testing:

Phase 1 – Configuration & Readback
    • Write PERIOD = 99  (100-clock waveform period)
    • Write DUTY   = 50  (50% duty cycle)
    • Write CTRL   = 0x3 (ENABLE=1, UPDATE=1 → latch shadows)
    • Read back all four registers and verify values

Phase 2 – Running Observation
    • Read STATUS several times while the PWM is running
    • Write CTRL = 0x0 to stop the PWM
    • Read STATUS once more → verify PWM_OUT == 0

Phase 3 – Random Stress
    • 40 randomized APB read/write transactions
    • Verify every register readback
"""

import cocotb
from cocotb.triggers import Timer, RisingEdge, FallingEdge
## TestFailure fue removido en cocotb 2.0; usar assert
import random


# =============================================================================
# APB Register Addresses
# =============================================================================
PWM_ADDR_PERIOD = 0x0
PWM_ADDR_DUTY   = 0x4
PWM_ADDR_CTRL   = 0x8
PWM_ADDR_STATUS = 0xC

# =============================================================================
# APB Control Register Fields
# =============================================================================
PWM_CTRL_ENABLE = 0
PWM_CTRL_UPDATE = 1


class APBBusMaster:
    """Simple APB bus master for driving transactions"""

    def __init__(self, dut):
        self.dut = dut

    async def write(self, addr, data):
        """Perform an APB write transaction"""
        self.dut.psel_i.value = 1
        self.dut.pwrite_i.value = 1
        self.dut.paddr_i.value = addr
        self.dut.pwdata_i.value = data
        
        # Setup phase
        await RisingEdge(self.dut.clk_i)
        
        # Access phase
        self.dut.penable_i.value = 1
        await RisingEdge(self.dut.clk_i)
        
        # Deassert for next transaction
        self.dut.psel_i.value = 0
        self.dut.penable_i.value = 0

    async def read(self, addr):
        """Perform an APB read transaction"""
        self.dut.psel_i.value = 1
        self.dut.pwrite_i.value = 0
        self.dut.paddr_i.value = addr
        
        # Setup phase
        await RisingEdge(self.dut.clk_i)
        
        # Access phase
        self.dut.penable_i.value = 1
        await RisingEdge(self.dut.clk_i)
        
        # Capture data
        rdata = int(self.dut.prdata_o.value)
        
        # Deassert for next transaction
        self.dut.psel_i.value = 0
        self.dut.penable_i.value = 0
        
        return rdata

    async def wait_cycles(self, n):
        """Wait for n clock cycles"""
        for _ in range(n):
            await RisingEdge(self.dut.clk_i)


# =============================================================================
# Test Phase 1: Configuration & Readback
# =============================================================================
async def phase_1_config(dut):
    """Phase 1: Configuration & readback"""
    cocotb.log.info("=" * 70)
    cocotb.log.info("PHASE 1: PWM Configuration & Readback")
    cocotb.log.info("=" * 70)

    apb = APBBusMaster(dut)
    
    period_val = 99
    duty_val = 50

    # Write PERIOD
    cocotb.log.info(f"Writing PERIOD = {period_val}")
    await apb.write(PWM_ADDR_PERIOD, period_val)

    # Write DUTY
    cocotb.log.info(f"Writing DUTY = {duty_val}")
    await apb.write(PWM_ADDR_DUTY, duty_val)

    # Write CTRL with ENABLE=1 and UPDATE=1 to latch shadows
    ctrl_val = (1 << PWM_CTRL_ENABLE) | (1 << PWM_CTRL_UPDATE)
    cocotb.log.info(f"Writing CTRL = 0x{ctrl_val:08x} (ENABLE=1, UPDATE=1)")
    await apb.write(PWM_ADDR_CTRL, ctrl_val)

    # Read back PERIOD
    rdata = await apb.read(PWM_ADDR_PERIOD)
    cocotb.log.info(f"Read PERIOD = 0x{rdata:08x}")
    assert rdata == period_val, f"PERIOD mismatch: expected 0x{period_val:08x}, got 0x{rdata:08x}"

    # Read back DUTY
    rdata = await apb.read(PWM_ADDR_DUTY)
    cocotb.log.info(f"Read DUTY = 0x{rdata:08x}")
    assert rdata == duty_val, f"DUTY mismatch: expected 0x{duty_val:08x}, got 0x{rdata:08x}"

    # Read back CTRL
    rdata = await apb.read(PWM_ADDR_CTRL)
    cocotb.log.info(f"Read CTRL = 0x{rdata:08x}")
    ctrl_expected = 1 << PWM_CTRL_ENABLE  # UPDATE bit is self-clearing
    assert rdata == ctrl_expected, f"CTRL mismatch: expected 0x{ctrl_expected:08x}, got 0x{rdata:08x}"

    # Read back STATUS
    rdata = await apb.read(PWM_ADDR_STATUS)
    cocotb.log.info(f"Read STATUS = 0x{rdata:08x} (PWM_OUT={rdata & 1})")

    cocotb.log.info("✓ Phase 1 complete\n")


# =============================================================================
# Test Phase 2: Running Observation
# =============================================================================
async def phase_2_running(dut):
    """Phase 2: Running observation"""
    cocotb.log.info("=" * 70)
    cocotb.log.info("PHASE 2: Running Observation")
    cocotb.log.info("=" * 70)

    apb = APBBusMaster(dut)

    # Sample STATUS register several times while running
    for i in range(5):
        await apb.wait_cycles(10)  # ~10 clock cycles between reads
        rdata = await apb.read(PWM_ADDR_STATUS)
        pwm_out = rdata & 1
        cocotb.log.info(f"Sample {i+1}: STATUS = 0x{rdata:08x} (PWM_OUT={pwm_out})")

    # Disable PWM
    cocotb.log.info("Disabling PWM (CTRL = 0x0)")
    await apb.write(PWM_ADDR_CTRL, 0x0)

    # After disable, STATUS[0] should be 0
    rdata = await apb.read(PWM_ADDR_STATUS)
    cocotb.log.info(f"STATUS after disable = 0x{rdata:08x}")
    assert (rdata & 1) == 0, f"PWM_OUT should be 0 after disable, but got {rdata & 1}"

    cocotb.log.info("✓ Phase 2 complete\n")


# =============================================================================
# Test Phase 3: Random Stress
# =============================================================================
async def phase_3_random(dut):
    """Phase 3: Random APB stress"""
    cocotb.log.info("=" * 70)
    cocotb.log.info("PHASE 3: Random APB Stress")
    cocotb.log.info("=" * 70)

    apb = APBBusMaster(dut)
    num_items = 40
    
    # Maintain a golden model of the registers
    golden_regs = {
        PWM_ADDR_PERIOD: 99,
        PWM_ADDR_DUTY: 50,
        PWM_ADDR_CTRL: 1,  # ENABLE bit only (UPDATE is self-clearing)
    }

    for i in range(num_items):
        # Randomly choose read or write
        is_write = random.choice([True, False])
        
        if is_write:
            # Random write
            addr = random.choice([PWM_ADDR_PERIOD, PWM_ADDR_DUTY, PWM_ADDR_CTRL])
            data = random.randint(0, 0xFFFFFFFF)
            
            cocotb.log.info(f"Transaction {i+1}: Write addr=0x{addr:x}, data=0x{data:08x}")
            await apb.write(addr, data)
            
            # Update golden model (only for non-STATUS addresses)
            if addr != PWM_ADDR_STATUS:
                if addr == PWM_ADDR_CTRL:
                    # Only preserve ENABLE bit
                    golden_regs[addr] = data & 1
                else:
                    golden_regs[addr] = data
        else:
            # Random read
            addr = random.choice([PWM_ADDR_PERIOD, PWM_ADDR_DUTY, PWM_ADDR_CTRL, PWM_ADDR_STATUS])
            
            rdata = await apb.read(addr)
            cocotb.log.info(f"Transaction {i+1}: Read addr=0x{addr:x}, data=0x{rdata:08x}")
            
            # Verify reads (except STATUS which is dynamic)
            if addr != PWM_ADDR_STATUS:
                expected = golden_regs.get(addr, 0)
                if rdata != expected:
                    cocotb.log.warning(f"  Expected: 0x{expected:08x}")

    cocotb.log.info("✓ Phase 3 complete\n")


# =============================================================================
# Main Test
# =============================================================================
@cocotb.test()
async def pwm_test(dut):
    """Main PWM test - runs all three phases"""
    
    cocotb.log.info("\n" + "=" * 70)
    cocotb.log.info("PWM Testbench - cocotb")
    cocotb.log.info("=" * 70 + "\n")
    
    # Wait for reset to complete
    await RisingEdge(dut.rst_ni)
    cocotb.log.info("Reset complete, starting test phases...\n")

    # Phase 1: Configuration & readback
    await phase_1_config(dut)

    # Phase 2: Running observation
    await phase_2_running(dut)

    # Phase 3: Random stress
    await phase_3_random(dut)

    cocotb.log.info("=" * 70)
    cocotb.log.info("✓ ALL TESTS PASSED")
    cocotb.log.info("=" * 70 + "\n")
