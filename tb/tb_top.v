// =============================================================================
// tb_top - Testbench top-level module for cocotb
//
// Minimal testbench wrapper that connects the DUT and provides
// clock/reset for cocotb to drive.
// =============================================================================

`timescale 1ns/1ps

module tb_top;

    // -------------------------------------------------------------------------
    // Clock and Reset
    // -------------------------------------------------------------------------
    reg clk_i;
    reg rst_ni;

    // -------------------------------------------------------------------------
    // APB Signals
    // -------------------------------------------------------------------------
    reg                    psel_i;
    reg                    penable_i;
    reg                    pwrite_i;
    reg  [3:0]             paddr_i;
    reg  [31:0]            pwdata_i;
    wire [31:0]            prdata_o;
    wire                   pready_o;
    wire                   pslverr_o;

    // -------------------------------------------------------------------------
    // PWM Output
    // -------------------------------------------------------------------------
    wire                   pwm_o;

    // -------------------------------------------------------------------------
    // DUT instantiation
    // -------------------------------------------------------------------------
    pwm #(
        .DATA_WIDTH(32),
        .ADDR_WIDTH(4)
    ) dut (
        .clk_i(clk_i),
        .rst_ni(rst_ni),
        .psel_i(psel_i),
        .penable_i(penable_i),
        .pwrite_i(pwrite_i),
        .paddr_i(paddr_i),
        .pwdata_i(pwdata_i),
        .prdata_o(prdata_o),
        .pready_o(pready_o),
        .pslverr_o(pslverr_o),
        .pwm_o(pwm_o)
    );

    // -------------------------------------------------------------------------
    // Clock generation (100 MHz → 10 ns period)
    // -------------------------------------------------------------------------
    initial begin
        clk_i = 1'b0;
        forever #5 clk_i = ~clk_i;
    end

    // -------------------------------------------------------------------------
    // Reset generation (active-low, 8 cycle pulse)
    // -------------------------------------------------------------------------
    initial begin
        rst_ni = 1'b0;
        repeat (8) @(posedge clk_i);
        rst_ni = 1'b1;
    end

    // -------------------------------------------------------------------------
    // Initial values
    // -------------------------------------------------------------------------
    initial begin
        psel_i    = 1'b0;
        penable_i = 1'b0;
        pwrite_i  = 1'b0;
        paddr_i   = 4'b0;
        pwdata_i  = 32'b0;
    end

endmodule
