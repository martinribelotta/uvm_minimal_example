// =============================================================================
// tb_top - Testbench top-level module
//
//  ┌──────────────────────────────────────────┐
//  │  tb_top                                  │
//  │  ┌──────────────┐   ┌─────────────────┐  │
//  │  │   pwm_if     │───│   pwm  (DUT)    │  │
//  │  │  (APB+pwm)   │   │  APB + shadow   │  │
//  │  └──────────────┘   └─────────────────┘  │
//  │       │                                  │
//  │  uvm_config_db::set(vif)                 │
//  │  run_test("pwm_test")                    │
//  └──────────────────────────────────────────┘
// =============================================================================
`timescale 1ns/1ps

module tb_top;

    import uvm_pkg::*;
    `include "uvm_macros.svh"
    import pwm_pkg::*;

    // -------------------------------------------------------------------------
    // Clock generation  (100 MHz  →  T = 10 ns)
    // -------------------------------------------------------------------------
    logic clk_i;
    initial clk_i = 1'b0;
    always #5 clk_i = ~clk_i;

    // -------------------------------------------------------------------------
    // Reset generation  (active-low, 8-cycle reset pulse)
    // -------------------------------------------------------------------------
    logic rst_ni;
    initial begin
        rst_ni = 1'b0;
        repeat (8) @(posedge clk_i);
        rst_ni = 1'b1;
    end

    // -------------------------------------------------------------------------
    // Interface instance
    // -------------------------------------------------------------------------
    pwm_if dut_if (.clk_i(clk_i), .rst_ni(rst_ni));

    // -------------------------------------------------------------------------
    // DUT instance
    // -------------------------------------------------------------------------
    pwm #(
        .DATA_WIDTH(32),
        .ADDR_WIDTH(4)
    ) dut (
        .clk_i    (clk_i),
        .rst_ni   (rst_ni),
        .psel_i   (dut_if.psel_i),
        .penable_i (dut_if.penable_i),
        .pwrite_i  (dut_if.pwrite_i),
        .paddr_i   (dut_if.paddr_i),
        .pwdata_i  (dut_if.pwdata_i),
        .prdata_o  (dut_if.prdata_o),
        .pready_o  (dut_if.pready_o),
        .pslverr_o (dut_if.pslverr_o),
        .pwm_o     (dut_if.pwm_o)
    );

    // -------------------------------------------------------------------------
    // UVM start-up
    // -------------------------------------------------------------------------
    initial begin
        // Publish virtual interface to every component under uvm_test_top
        uvm_config_db #(virtual pwm_if)::set(null, "uvm_test_top.*", "vif", dut_if);
        // Launch the test (name can be overridden with +UVM_TESTNAME=...)
        run_test("pwm_test");
    end

endmodule
