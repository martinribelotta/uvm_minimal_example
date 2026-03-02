// =============================================================================
// pwm_test_corner_cases – Tests for boundary conditions and edge cases
//
// PURPOSE:
//   Test behavior under extreme and boundary conditions:
//   - Minimum values (0)
//   - Maximum values (2^32-1)
//   - DUTY > PERIOD (overflow)
//   - Rapid configuration changes
//
// EDUCATIONAL:
//   Corner cases are where bugs hide. A robust testbench must test
//   not only the "happy case" but also the limits.
// =============================================================================
class pwm_test_corner_cases extends uvm_test;
    `uvm_component_utils(pwm_test_corner_cases)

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

        phase.raise_objection(this, "pwm_test_corner_cases running");

        // =====================================================================
        // Test 1: Minimum values (PERIOD=0, DUTY=0)
        // =====================================================================
        `uvm_info("TEST", "=== Corner Case 1: Minimum values (0, 0) ===", UVM_LOW)
        wr        = pwm_write_seq::type_id::create("wr_period_min");
        wr.addr   = PWM_ADDR_PERIOD;
        wr.data   = 32'd0;      // PERIOD = 0 → 1 clock cycle
        wr.start(env.agent.seqr);

        wr        = pwm_write_seq::type_id::create("wr_duty_min");
        wr.addr   = PWM_ADDR_DUTY;
        wr.data   = 32'd0;      // DUTY = 0 → PWM always off
        wr.start(env.agent.seqr);

        wr        = pwm_write_seq::type_id::create("wr_ctrl_enable_min");
        wr.addr   = PWM_ADDR_CTRL;
        wr.data   = 32'h0000_0003;  // ENABLE + UPDATE
        wr.start(env.agent.seqr);

        #20;    // Let it run a few cycles
        rd      = pwm_read_seq::type_id::create("rd_status_min");
        rd.addr = PWM_ADDR_STATUS;
        rd.start(env.agent.seqr);
        `uvm_info("TEST", $sformatf("STATUS (min values) = 0x%08h (expect 0)", rd.rdata), UVM_MEDIUM)

        // =====================================================================
        // Test 2: Maximum values (PERIOD=max, DUTY=max)
        // =====================================================================
        `uvm_info("TEST", "=== Corner Case 2: Maximum values (large, large) ===", UVM_LOW)
        wr        = pwm_write_seq::type_id::create("wr_period_max");
        wr.addr   = PWM_ADDR_PERIOD;
        wr.data   = 32'hFFFF_FFFF;
        wr.start(env.agent.seqr);

        wr        = pwm_write_seq::type_id::create("wr_duty_max");
        wr.addr   = PWM_ADDR_DUTY;
        wr.data   = 32'hFFFF_FFFF;
        wr.start(env.agent.seqr);

        wr        = pwm_write_seq::type_id::create("wr_ctrl_enable_max");
        wr.addr   = PWM_ADDR_CTRL;
        wr.data   = 32'h0000_0003;  // ENABLE + UPDATE
        wr.start(env.agent.seqr);

        #50;    // Let counter increment
        rd      = pwm_read_seq::type_id::create("rd_status_max");
        rd.addr = PWM_ADDR_STATUS;
        rd.start(env.agent.seqr);
        `uvm_info("TEST", $sformatf("STATUS (max values) = 0x%08h (expect 0x1 - PWM always ON)",
                  rd.rdata), UVM_MEDIUM)

        // =====================================================================
        // Test 3: DUTY > PERIOD (overflow/saturation case)
        // =====================================================================
        `uvm_info("TEST", "=== Corner Case 3: DUTY > PERIOD ===", UVM_LOW)
        wr        = pwm_write_seq::type_id::create("wr_period_small_duty_large");
        wr.addr   = PWM_ADDR_PERIOD;
        wr.data   = 32'd10;
        wr.start(env.agent.seqr);

        wr        = pwm_write_seq::type_id::create("wr_duty_large");
        wr.addr   = PWM_ADDR_DUTY;
        wr.data   = 32'd100;    // DUTY > PERIOD
        wr.start(env.agent.seqr);

        wr        = pwm_write_seq::type_id::create("wr_ctrl_enable_overflow");
        wr.addr   = PWM_ADDR_CTRL;
        wr.data   = 32'h0000_0003;
        wr.start(env.agent.seqr);

        #200;   // Run for several cycles
        rd      = pwm_read_seq::type_id::create("rd_status_overflow");
        rd.addr = PWM_ADDR_STATUS;
        rd.start(env.agent.seqr);
        `uvm_info("TEST", $sformatf("STATUS (duty>period) = 0x%08h (expect 0x1 - always ON)",
                  rd.rdata), UVM_MEDIUM)

        // =====================================================================
        // Test 4: Rapid configuration changes (shadow register updates)
        // =====================================================================
        `uvm_info("TEST", "=== Corner Case 4: Rapid configuration changes ===", UVM_LOW)
        repeat (3) begin
            wr      = pwm_write_seq::type_id::create("wr_rapid_period");
            wr.addr = PWM_ADDR_PERIOD;
            wr.data = $urandom_range(20, 100);
            wr.start(env.agent.seqr);

            wr      = pwm_write_seq::type_id::create("wr_rapid_duty");
            wr.addr = PWM_ADDR_DUTY;
            wr.data = $urandom_range(0, 100);
            wr.start(env.agent.seqr);

            wr      = pwm_write_seq::type_id::create("wr_rapid_update");
            wr.addr = PWM_ADDR_CTRL;
            wr.data = 32'h0000_0003;   // ENABLE + UPDATE
            wr.start(env.agent.seqr);

            #50;
        end
        `uvm_info("TEST", "Rapid changes completed without errors", UVM_MEDIUM)

        // =====================================================================
        // Test 5: Disable then enable (state transitions)
        // =====================================================================
        `uvm_info("TEST", "=== Corner Case 5: PWM state transitions ===", UVM_LOW)

        // Configure
        wr      = pwm_write_seq::type_id::create("wr_period_state");
        wr.addr = PWM_ADDR_PERIOD;
        wr.data = 32'd50;
        wr.start(env.agent.seqr);

        wr      = pwm_write_seq::type_id::create("wr_duty_state");
        wr.addr = PWM_ADDR_DUTY;
        wr.data = 32'd25;
        wr.start(env.agent.seqr);

        wr      = pwm_write_seq::type_id::create("wr_ctrl_enable_state");
        wr.addr = PWM_ADDR_CTRL;
        wr.data = 32'h0000_0003;   // ENABLE
        wr.start(env.agent.seqr);

        #100;   // Run a bit

        // Disable
        wr      = pwm_write_seq::type_id::create("wr_ctrl_disable");
        wr.addr = PWM_ADDR_CTRL;
        wr.data = 32'h0000_0000;   // Disable
        wr.start(env.agent.seqr);

        #50;
        rd      = pwm_read_seq::type_id::create("rd_status_disabled");
        rd.addr = PWM_ADDR_STATUS;
        rd.start(env.agent.seqr);
        `uvm_info("TEST", $sformatf("STATUS (after disable) = 0x%08h (expect 0)",
                  rd.rdata), UVM_MEDIUM)

        // Re-enable
        wr      = pwm_write_seq::type_id::create("wr_ctrl_reenable");
        wr.addr = PWM_ADDR_CTRL;
        wr.data = 32'h0000_0003;   // ENABLE again
        wr.start(env.agent.seqr);

        #100;
        rd      = pwm_read_seq::type_id::create("rd_status_reenabled");
        rd.addr = PWM_ADDR_STATUS;
        rd.start(env.agent.seqr);
        `uvm_info("TEST", $sformatf("STATUS (after re-enable) = 0x%08h (expect 0x1)",
                  rd.rdata), UVM_MEDIUM)

        #20;
        phase.drop_objection(this, "pwm_test_corner_cases done");
    endtask

endclass

