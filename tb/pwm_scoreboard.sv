// =============================================================================
// UVM Scoreboard – register-model checker for the PWM DUT
//
// EDUCATIONAL CONCEPT:
//   The Scoreboard is the "judge" of verification. It maintains a
//   software model (reference model) of the DUT and verifies that its
//   behavior is correct.
//
// VERIFICATION STRATEGY:
//   Compares actual (observed) behavior against expected (predicted).
//   This detects bugs that wouldn't appear in simple simulations.
//
// REFERENCE MODEL:
//   - Replicates DUT register logic in software
//   - Updated with each write (WRITE)
//   - Used to predict reads (READ)
//   - Simpler than RTL, easy to validate manually
//
// WRITE FLOW:
//   1. Monitor captures write to PERIOD register
//   2. Scoreboard: period_shadow_ref = written value
//   3. On next read: verify that PRDATA == period_shadow_ref
//
// SPECIAL CASES:
//   - CTRL[UPDATE]: Doesn't change shadow regs (only active), so not
//     reflected in period_shadow_ref
//   - STATUS[0] when PWM running: unpredictable, reported but not failed
//   - STATUS[0] when PWM stopped: MUST be 0, verified
//
// FINAL REPORT:
//   - PASS/FAIL counter
//   - Summary showing verification success
//   - If fail_count > 0, simulation marked as TEST FAILED
// =============================================================================
class pwm_scoreboard extends uvm_scoreboard;
    `uvm_component_utils(pwm_scoreboard)

    uvm_analysis_imp #(pwm_seq_item, pwm_scoreboard) analysis_export;

    // -------------------------------------------------------------------------
    // Reference model state (initialised to DUT reset values)
    // -------------------------------------------------------------------------
    logic [31:0] period_shadow_ref = 32'd255;
    logic [31:0] duty_shadow_ref   = 32'd127;
    logic        ctrl_enable_ref   = 1'b0;

    int unsigned pass_count = 0;
    int unsigned fail_count = 0;

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        analysis_export = new("analysis_export", this);
    endfunction

    // -------------------------------------------------------------------------
    // Called by monitor on every completed APB transfer
    // -------------------------------------------------------------------------
    function void write(pwm_seq_item trans);

        if (trans.direction == APB_WRITE) begin
            // ----------------------------------------------------------------
            // Update reference model
            // ----------------------------------------------------------------
            case (trans.addr)
                PWM_ADDR_PERIOD: period_shadow_ref = trans.wdata;
                PWM_ADDR_DUTY:   duty_shadow_ref   = trans.wdata;
                PWM_ADDR_CTRL:   ctrl_enable_ref   = trans.wdata[0];
                                 // bit[1]=UPDATE: only affects active regs (not shadow)
                PWM_ADDR_STATUS: ; // read-only; write ignored by DUT
                default: ;
            endcase
            `uvm_info("SB", $sformatf("WR | %s", trans.convert2string()), UVM_HIGH)

        end else begin
            // ----------------------------------------------------------------
            // Compare read data against reference model
            // ----------------------------------------------------------------
            logic [31:0] expected;
            logic        skip_check = 1'b0;

            case (trans.addr)
                PWM_ADDR_PERIOD: expected = period_shadow_ref;
                PWM_ADDR_DUTY:   expected = duty_shadow_ref;
                PWM_ADDR_CTRL:   expected = {30'b0, 1'b0, ctrl_enable_ref};
                PWM_ADDR_STATUS: begin
                    if (ctrl_enable_ref) begin
                        // PWM is running: STATUS[0] is non-deterministic
                        `uvm_info("SB", $sformatf(
                            "RD  | STATUS = 0x%08h (PWM running – skipping check)",
                            trans.rdata), UVM_MEDIUM)
                        skip_check = 1'b1;
                    end else begin
                        // PWM is stopped: output must be 0
                        expected = 32'h0;
                    end
                end
                default: begin
                    `uvm_warning("SB", $sformatf("Unknown addr 0x%01h in read", trans.addr))
                    skip_check = 1'b1;
                end
            endcase

            if (!skip_check) begin
                if (trans.rdata === expected) begin
                    `uvm_info("SB", $sformatf("PASS | %s | expected=0x%08h",
                              trans.convert2string(), expected), UVM_HIGH)
                    pass_count++;
                end else begin
                    `uvm_error("SB", $sformatf("FAIL | %s | expected=0x%08h got=0x%08h",
                               trans.convert2string(), expected, trans.rdata))
                    fail_count++;
                end
            end
        end
    endfunction

    // -------------------------------------------------------------------------
    // Summary report
    // -------------------------------------------------------------------------
    function void report_phase(uvm_phase phase);
        `uvm_info("SB", $sformatf(
            "\n==============================\n  PWM Scoreboard Summary\n  PASS : %0d\n  FAIL : %0d\n==============================",
            pass_count, fail_count), UVM_LOW)
        if (fail_count != 0)
            `uvm_error("SB", "*** TEST FAILED ***")
        else
            `uvm_info("SB", "*** TEST PASSED ***", UVM_LOW)
    endfunction

endclass
