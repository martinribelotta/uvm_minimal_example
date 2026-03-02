// =============================================================================
// pwm_pkg – UVM package containing all PWM testbench classes
//
// EDUCATIONAL CONCEPT:
//   A UVM package groups all testbench components under a single
//   namespace. It facilitates compilation, reuse, and avoids name conflicts.
//
// COMPILATION ORDER:
//   Order matters in SystemVerilog. Base classes must be compiled
//   before derived classes. The order is:
//
//   1. seq_item      ← Data definition (no dependencies)
//   2. sequence      ← Generators (use seq_item)
//   3. driver        ← Active BFM (use seq_item)
//   4. monitor       ← Passive observer (use seq_item)
//   5. scoreboard    ← Verifier (uses seq_item)
//   6. agent         ← Container (uses driver, monitor)
//   7. env           ← Environment (uses agent, scoreboard)
//   8. test          ← Tests (use env)
//   9. coverage      ← Coverage functions (optional)
//  10. extra tests   ← Corner cases, error handling
//
// FACTORY REGISTRATION:
//   The macros uvm_*_utils allow UVM to create objects dynamically
//   without explicit new. This enables component override at runtime
//   (strategic design pattern).
// =============================================================================
package pwm_pkg;

    import uvm_pkg::*;
    `include "uvm_macros.svh"

    // =========================================================================
    // APB register byte addresses
    // =========================================================================
    localparam logic [3:0] PWM_ADDR_PERIOD = 4'h0;
    localparam logic [3:0] PWM_ADDR_DUTY   = 4'h4;
    localparam logic [3:0] PWM_ADDR_CTRL   = 4'h8;
    localparam logic [3:0] PWM_ADDR_STATUS = 4'hC;

    // =========================================================================
    // APB transaction direction
    // =========================================================================
    typedef enum bit { APB_READ = 1'b0, APB_WRITE = 1'b1 } apb_dir_e;

    // =========================================================================
    // Testbench class includes
    // Critical order to avoid "undefined identifier" errors
    // =========================================================================
    
    // Base data types
    `include "pwm_seq_item.sv"
    
    // Stimulus generators
    `include "pwm_sequence.sv"
    
    // BFM components (active + passive)
    `include "pwm_driver.sv"
    `include "pwm_monitor.sv"
    
    // Verification: scoreboard + coverage
    `include "pwm_scoreboard.sv"
    // `include "pwm_coverage.sv"  // TODO: Fix coverage initialization
    
    // Testbench hierarchy
    `include "pwm_agent.sv"
    `include "pwm_env.sv"
    
    // Tests
    `include "pwm_test.sv"
    `include "pwm_test_corner_cases.sv"
    `include "pwm_test_error_handling.sv"
endpackage