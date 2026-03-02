// =============================================================================
// UVM Test – top-level test for the PWM DUT
//
// Scenario:
//   Phase 1 – Configuration & readback
//     • Write PERIOD = 99  (100-clock waveform period)
//     • Write DUTY   = 50  (50 % duty cycle)
//     • Write CTRL   = 0x3 (ENABLE=1, UPDATE=1 → latch shadows)
//     • Read back all four registers; scoreboard verifies each
//
//   Phase 2 – Running observation
//     • Read STATUS several times while the PWM is running
//     • Write CTRL = 0x0 to stop the PWM
//     • Read STATUS once more → scoreboard checks PWM_OUT == 0
//
//   Phase 3 – Random stress
//     • 40 randomised APB read/write transactions
//     • Scoreboard verifies every register readback
// =============================================================================
class pwm_test extends uvm_test;
    `uvm_component_utils(pwm_test)

    pwm_env env;

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        env = pwm_env::type_id::create("env", this);
    endfunction

    task run_phase(uvm_phase phase);
        pwm_config_seq cfg_seq;
        pwm_write_seq  wr;
        pwm_read_seq   rd;
        pwm_rand_seq   rand_seq;

        phase.raise_objection(this, "pwm_test running");

        `uvm_info("TEST", "=== Phase 1: PWM configuration & readback ===", UVM_LOW)
        cfg_seq            = pwm_config_seq::type_id::create("cfg_seq");
        cfg_seq.period_val = 32'd99;
        cfg_seq.duty_val   = 32'd50;
        cfg_seq.start(env.agent.seqr);

        // ----------------------------------------------------------------
        // Phase 2 – let the PWM run for ~500 ns, sample STATUS periodically
        // ----------------------------------------------------------------
        `uvm_info("TEST", "=== Phase 2: Running observation ===", UVM_LOW)
        repeat (5) begin
            #100;   // ~10 clock cycles between reads
            rd      = pwm_read_seq::type_id::create("rd_status");
            rd.addr = PWM_ADDR_STATUS;
            rd.start(env.agent.seqr);
            `uvm_info("TEST", $sformatf("STATUS = 0x%08h (pwm_out=%0b)",
                      rd.rdata, rd.rdata[0]), UVM_MEDIUM)
        end

        // Disable PWM
        wr      = pwm_write_seq::type_id::create("wr_disable");
        wr.addr = PWM_ADDR_CTRL;
        wr.data = 32'h0;   // ENABLE=0
        wr.start(env.agent.seqr);

        // After disable, STATUS[0] must be 0
        rd      = pwm_read_seq::type_id::create("rd_status_off");
        rd.addr = PWM_ADDR_STATUS;
        rd.start(env.agent.seqr);
        `uvm_info("TEST", $sformatf("STATUS after disable = 0x%08h (expect 0x0)",
                  rd.rdata), UVM_LOW)

        // ----------------------------------------------------------------
        // Phase 3 – randomised stress
        // ----------------------------------------------------------------
        `uvm_info("TEST", "=== Phase 3: Random APB stress ===", UVM_LOW)
        rand_seq           = pwm_rand_seq::type_id::create("rand_seq");
        rand_seq.num_items = 40;
        rand_seq.start(env.agent.seqr);

        #20;   // drain time

        phase.drop_objection(this, "pwm_test done");
    endtask

endclass
