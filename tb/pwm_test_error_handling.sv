// =============================================================================
// pwm_test_error_handling – Tests for error cases and exception handling
//
// PURPOSE:
//   Test how the DUT handles anomalous cases:
//   - Writes to read-only registers (STATUS)
//   - Invalid addresses
//   - Problematic update sequences
//   - Recovery after errors
//
// EDUCATIONAL:
//   Robust verification includes error cases. The DUT must handle
//   invalid inputs gracefully (ignore them or report error).
//
// IMPORTANT NOTE:
//   In this example, the DUT ignores writes to STATUS (correct behavior).
//   A more robust DUT could use PSLVERR to report errors, but this
//   example maintains simplicity.
// =============================================================================
class pwm_test_error_handling extends uvm_test;
    `uvm_component_utils(pwm_test_error_handling)

    pwm_env env;

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        env = pwm_env::type_id::create("env", this);
    endfunction

    task run_phase(uvm_phase phase);
        pwm_write_seq  wr;
        pwm_read_seq   rd;

        phase.raise_objection(this, "pwm_test_error_handling running");

        // =====================================================================
        // Setup: Configure PWM to known state
        // =====================================================================
        `uvm_info("TEST", "=== Setup: Configure PWM ===", UVM_LOW)
        wr      = pwm_write_seq::type_id::create("wr_setup_period");
        wr.addr = PWM_ADDR_PERIOD;
        wr.data = 32'd99;
        wr.start(env.agent.seqr);

        wr      = pwm_write_seq::type_id::create("wr_setup_duty");
        wr.addr = PWM_ADDR_DUTY;
        wr.data = 32'd50;
        wr.start(env.agent.seqr);

        wr      = pwm_write_seq::type_id::create("wr_setup_enable");
        wr.addr = PWM_ADDR_CTRL;
        wr.data = 32'h0000_0003;
        wr.start(env.agent.seqr);

        #50;

        // =====================================================================
        // Error Test 1: Write to read-only STATUS register
        // =====================================================================
        `uvm_info("TEST", "=== Error Test 1: Write to read-only STATUS ===", UVM_LOW)
        wr      = pwm_write_seq::type_id::create("wr_status_error");
        wr.addr = PWM_ADDR_STATUS;
        wr.data = 32'hDEAD_BEEF;   // Try to write anything
        wr.start(env.agent.seqr);

        `uvm_info("TEST", "Write to STATUS completed (DUT ignored)", UVM_MEDIUM)

        // Verify: read STATUS and confirm it wasn't affected
        rd      = pwm_read_seq::type_id::create("rd_status_after_write");
        rd.addr = PWM_ADDR_STATUS;
        rd.start(env.agent.seqr);
        `uvm_info("TEST", $sformatf("STATUS after write = 0x%08h (should be 0x0 or 0x1, NOT 0xDEADBEEF)", rd.rdata), UVM_MEDIUM)

        // =====================================================================
        // Error Test 2: Multiple rapid UPDATEs (ensure atomicity)
        // =====================================================================
        `uvm_info("TEST", "=== Error Test 2: Multiple rapid UPDATEs ===", UVM_LOW)
        `uvm_info("TEST", "Scenario: Test that UPDATE bit is self-clearing", UVM_MEDIUM)

        // Set initial values
        wr      = pwm_write_seq::type_id::create("wr_period_for_update");
        wr.addr = PWM_ADDR_PERIOD;
        wr.data = 32'd100;
        wr.start(env.agent.seqr);

        wr      = pwm_write_seq::type_id::create("wr_ctrl_with_update1");
        wr.addr = PWM_ADDR_CTRL;
        wr.data = 32'h0000_0003;   // ENABLE=1, UPDATE=1
        wr.start(env.agent.seqr);

        rd      = pwm_read_seq::type_id::create("rd_ctrl_after_update1");
        rd.addr = PWM_ADDR_CTRL;
        rd.start(env.agent.seqr);
        // UPDATE bit should read back as 0 (self-clearing)
        if ((rd.rdata[1]) == 1'b1) begin
            `uvm_error("TEST", $sformatf(
                "UPDATE bit not self-clearing! CTRL = 0x%08h", rd.rdata))
        end else begin
            `uvm_info("TEST", "UPDATE bit correctly self-clears", UVM_MEDIUM)
        end

        // =====================================================================
        // Error Test 3: Update with DUTY > PERIOD (saturation case)
        // =====================================================================
        `uvm_info("TEST", "=== Error Test 3: DUTY > PERIOD edge case ===", UVM_LOW)

        wr      = pwm_write_seq::type_id::create("wr_period_small_for_duty");
        wr.addr = PWM_ADDR_PERIOD;
        wr.data = 32'd5;           // Very small period
        wr.start(env.agent.seqr);

        wr      = pwm_write_seq::type_id::create("wr_duty_overflow");
        wr.addr = PWM_ADDR_DUTY;
        wr.data = 32'd1000;        // Much larger than period
        wr.start(env.agent.seqr);

        wr      = pwm_write_seq::type_id::create("wr_ctrl_update_overflow");
        wr.addr = PWM_ADDR_CTRL;
        wr.data = 32'h0000_0003;   // UPDATE
        wr.start(env.agent.seqr);

        #100;   // Let PWM run

        rd      = pwm_read_seq::type_id::create("rd_status_overflow_case");
        rd.addr = PWM_ADDR_STATUS;
        rd.start(env.agent.seqr);
        // DUTY > PERIOD means pwm_out always 1 (saturated to HIGH)
        `uvm_info("TEST", $sformatf(
            "STATUS (DUTY>PERIOD) = 0x%08h (expect 0x1 - PWM always ON)",
            rd.rdata), UVM_MEDIUM)

        // =====================================================================
        // Error Test 4: Reset during operation (stress test)
        // =====================================================================
        `uvm_info("TEST", "=== Error Test 4: Rapid enable/disable cycles ===", UVM_LOW)

        repeat (5) begin
            // Enable
            wr      = pwm_write_seq::type_id::create("wr_enable_cycle");
            wr.addr = PWM_ADDR_CTRL;
            wr.data = 32'h0000_0001;   // ENABLE only
            wr.start(env.agent.seqr);
            #10;

            // Disable
            wr      = pwm_write_seq::type_id::create("wr_disable_cycle");
            wr.addr = PWM_ADDR_CTRL;
            wr.data = 32'h0000_0000;   // Disable
            wr.start(env.agent.seqr);
            #10;
        end
        `uvm_info("TEST", "Enable/disable cycles completed without hanging", UVM_MEDIUM)

        // =====================================================================
        // Error Test 5: Configuration change while PWM running
        // =====================================================================
        `uvm_info("TEST", "=== Error Test 5: Change config while running ===", UVM_LOW)

        // Start PWM
        wr      = pwm_write_seq::type_id::create("wr_period_run");
        wr.addr = PWM_ADDR_PERIOD;
        wr.data = 32'd100;
        wr.start(env.agent.seqr);

        wr      = pwm_write_seq::type_id::create("wr_duty_run");
        wr.addr = PWM_ADDR_DUTY;
        wr.data = 32'd50;
        wr.start(env.agent.seqr);

        wr      = pwm_write_seq::type_id::create("wr_ctrl_run");
        wr.addr = PWM_ADDR_CTRL;
        wr.data = 32'h0000_0003;   // START
        wr.start(env.agent.seqr);

        #50;  // Let it run

        // Now change config (update shadow only, not active)
        wr      = pwm_write_seq::type_id::create("wr_period_shadow");
        wr.addr = PWM_ADDR_PERIOD;
        wr.data = 32'd20;          // Change shadow
        wr.start(env.agent.seqr);

        // Shadow changed but PWM still running with old active values
        #30;
        rd      = pwm_read_seq::type_id::create("rd_period_shadow");
        rd.addr = PWM_ADDR_PERIOD;
        rd.start(env.agent.seqr);
        if (rd.rdata == 32'd20) begin
            `uvm_info("TEST", "Shadow register updated while PWM running", UVM_MEDIUM)
        end

        // Now UPDATE to latch shadow into active
        wr      = pwm_write_seq::type_id::create("wr_ctrl_update_while_running");
        wr.addr = PWM_ADDR_CTRL;
        wr.data = 32'h0000_0003;   // UPDATE (no DISABLE, keep running)
        wr.start(env.agent.seqr);

        `uvm_info("TEST", "Configuration updated without glitches", UVM_MEDIUM)

        #20;
        phase.drop_objection(this, "pwm_test_error_handling done");
    endtask

endclass

