// =============================================================================
// Virtual interface for the PWM APB DUT
// =============================================================================
interface pwm_if (
    input logic clk_i,
    input logic rst_ni
);

    // APB bus signals
    logic        psel_i;
    logic        penable_i;
    logic        pwrite_i;
    logic [3:0]  paddr_i;
    logic [31:0] pwdata_i;
    logic [31:0] prdata_o;
    logic        pready_o;
    logic        pslverr_o;

    // PWM output (observe-only from TB)
    logic        pwm_o;

    // -------------------------------------------------------------------------
    // Clocking block for the active driver
    // -------------------------------------------------------------------------
    clocking driver_cb @(posedge clk_i);
        default input #1step output #1;
        output psel_i, penable_i, pwrite_i, paddr_i, pwdata_i;
        input  prdata_o, pready_o, pslverr_o;
    endclocking

    // -------------------------------------------------------------------------
    // Clocking block for the passive monitor
    // -------------------------------------------------------------------------
    clocking monitor_cb @(posedge clk_i);
        default input #1step;
        input psel_i, penable_i, pwrite_i, paddr_i, pwdata_i;
        input prdata_o, pready_o, pslverr_o;
        input pwm_o;
    endclocking

    modport driver_mp  (clocking driver_cb,  input rst_ni);
    modport monitor_mp (clocking monitor_cb, input rst_ni);

endinterface
