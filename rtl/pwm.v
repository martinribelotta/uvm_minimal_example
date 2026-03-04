// =============================================================================
// PWM with APB slave interface and shadow registers
//
// Register map (byte-addressed, PADDR[3:0]):
//   0x0  PERIOD  – shadow period value
//                  Writes update the shadow register.
//                  Writing CTRL[UPDATE] copies shadow → active counter limit.
//   0x4  DUTY    – shadow duty value  (same shadow/active scheme as PERIOD)
//   0x8  CTRL    – control register
//                    [0] ENABLE : 1 = run PWM counter, 0 = hold counter at 0
//                    [1] UPDATE : writing 1 atomically latches PERIOD/DUTY
//                                 shadows into active registers (self-clearing;
//                                 always reads back as 0)
//   0xC  STATUS  – read-only status
//                    [0] PWM_OUT : current PWM output level
//
// Shadow register model:
//   APB writes to PERIOD / DUTY only touch the shadow registers, allowing the
//   host to stage a new period/duty pair before committing them atomically.
//   The commit happens on the same clock edge as the CTRL[UPDATE] write, so
//   the running waveform is never corrupted by a partial update.
//
// PWM waveform:
//   counter counts 0 … period_active, then wraps to 0.
//   pwm_out = 1  while counter < duty_active
//   pwm_out = 0  otherwise
//   Total period = (period_active + 1) clock cycles.
// =============================================================================

`timescale 1ns/1ps

module pwm #(
    parameter integer DATA_WIDTH = 32,
    parameter integer ADDR_WIDTH = 4
)(
    // APB interface
    input  wire                  clk_i,
    input  wire                  rst_ni,
    input  wire                  psel_i,
    input  wire                  penable_i,
    input  wire                  pwrite_i,
    input  wire [ADDR_WIDTH-1:0] paddr_i,
    input  wire [DATA_WIDTH-1:0] pwdata_i,
    output wire [DATA_WIDTH-1:0] prdata_o,
    output wire                  pready_o,
    output wire                  pslverr_o,

    // PWM output
    output wire                  pwm_o
);

    // -------------------------------------------------------------------------
    // Register byte addresses
    // -------------------------------------------------------------------------
    localparam ADDR_PERIOD = 4'h0;
    localparam ADDR_DUTY   = 4'h4;
    localparam ADDR_CTRL   = 4'h8;
    localparam ADDR_STATUS = 4'hC;

    // -------------------------------------------------------------------------
    // Shadow registers  (APB-visible)
    // -------------------------------------------------------------------------
    reg [DATA_WIDTH-1:0] period_shadow;
    reg [DATA_WIDTH-1:0] duty_shadow;
    reg                  ctrl_enable;

    // -------------------------------------------------------------------------
    // Active registers  (drive the PWM counter)
    // -------------------------------------------------------------------------
    reg [DATA_WIDTH-1:0] period_active;
    reg [DATA_WIDTH-1:0] duty_active;

    // -------------------------------------------------------------------------
    // PWM counter
    // -------------------------------------------------------------------------
    reg [DATA_WIDTH-1:0] counter;
    reg                  pwm_out;

    // -------------------------------------------------------------------------
    // APB handshake – zero wait-state slave
    // -------------------------------------------------------------------------
    assign pready_o  = 1'b1;
    assign pslverr_o = 1'b0;
    assign pwm_o     = pwm_out;

    // -------------------------------------------------------------------------
    // APB write + shadow / control logic
    // -------------------------------------------------------------------------
    always @(posedge clk_i or negedge rst_ni) begin
        if (!rst_ni) begin
            period_shadow <= 32'd255;
            duty_shadow   <= 32'd127;
            period_active <= 32'd255;
            duty_active   <= 32'd127;
            ctrl_enable   <= 1'b0;
        end else if (psel_i && penable_i && pwrite_i) begin
            case (paddr_i)
                ADDR_PERIOD: period_shadow <= pwdata_i;

                ADDR_DUTY:   duty_shadow   <= pwdata_i;

                ADDR_CTRL: begin
                    ctrl_enable <= pwdata_i[0];
                    // pwdata_i[1] = UPDATE: atomically latch shadows → active
                    if (pwdata_i[1]) begin
                        period_active <= period_shadow;
                        duty_active   <= duty_shadow;
                    end
                end

                ADDR_STATUS: ; // read-only; writes silently ignored

                default: ;
            endcase
        end
    end

    // -------------------------------------------------------------------------
    // APB read  (fully combinational)
    // -------------------------------------------------------------------------
    reg [DATA_WIDTH-1:0] prdata;
    assign prdata_o = prdata;

    always @(*) begin
        case (paddr_i)
            ADDR_PERIOD: prdata = period_shadow;
            ADDR_DUTY:   prdata = duty_shadow;
            ADDR_CTRL:   prdata = {{(DATA_WIDTH-1){1'b0}}, ctrl_enable};
            ADDR_STATUS: prdata = {{(DATA_WIDTH-1){1'b0}}, pwm_out};
            default:     prdata = {DATA_WIDTH{1'b0}};
        endcase
    end

    // -------------------------------------------------------------------------
    // PWM counter and output generation
    // -------------------------------------------------------------------------
    always @(posedge clk_i or negedge rst_ni) begin
        if (!rst_ni) begin
            counter <= {DATA_WIDTH{1'b0}};
            pwm_out <= 1'b0;
        end else if (ctrl_enable) begin
            if (counter >= period_active)
                counter <= {DATA_WIDTH{1'b0}};
            else
                counter <= counter + 1'b1;
            pwm_out <= (counter < duty_active) ? 1'b1 : 1'b0;
        end else begin
            counter <= {DATA_WIDTH{1'b0}};
            pwm_out <= 1'b0;
        end
    end

endmodule
