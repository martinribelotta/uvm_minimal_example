// =============================================================================
// UVM Sequences for the PWM APB testbench
//
//  pwm_write_seq   – single APB register write
//  pwm_read_seq    – single APB register read  (result in .rdata)
//  pwm_config_seq  – full PWM configuration + readback
//  pwm_rand_seq    – randomised read/write stream
// =============================================================================

// -----------------------------------------------------------------------------
// Single APB register write
// -----------------------------------------------------------------------------
class pwm_write_seq extends uvm_sequence #(pwm_seq_item);
    `uvm_object_utils(pwm_write_seq)

    logic [3:0]  addr = PWM_ADDR_CTRL;
    logic [31:0] data = 32'h0;

    function new(string name = "pwm_write_seq");
        super.new(name);
    endfunction

    task body();
        pwm_seq_item item = pwm_seq_item::type_id::create("item");
        start_item(item);
        item.direction = APB_WRITE;
        item.addr      = addr;
        item.wdata     = data;
        finish_item(item);
    endtask

endclass

// -----------------------------------------------------------------------------
// Single APB register read  (result returned via .rdata)
// -----------------------------------------------------------------------------
class pwm_read_seq extends uvm_sequence #(pwm_seq_item);
    `uvm_object_utils(pwm_read_seq)

    logic [3:0]  addr  = PWM_ADDR_STATUS;
    logic [31:0] rdata = 32'h0;   // populated after finish_item

    function new(string name = "pwm_read_seq");
        super.new(name);
    endfunction

    task body();
        pwm_seq_item item = pwm_seq_item::type_id::create("item");
        start_item(item);
        item.direction = APB_READ;
        item.addr      = addr;
        item.wdata     = '0;
        finish_item(item);
        rdata = item.rdata;   // driver wrote this back
    endtask

endclass

// -----------------------------------------------------------------------------
// Full PWM configuration sequence
//   1. Write PERIOD shadow register
//   2. Write DUTY   shadow register
//   3. Write CTRL = ENABLE | UPDATE  → latches shadows into active regs
//   4. Read back PERIOD, DUTY, CTRL, STATUS
// -----------------------------------------------------------------------------
class pwm_config_seq extends uvm_sequence #(pwm_seq_item);
    `uvm_object_utils(pwm_config_seq)

    // Default: 100-cycle period, 50 % duty cycle
    logic [31:0] period_val = 32'd99;
    logic [31:0] duty_val   = 32'd50;

    function new(string name = "pwm_config_seq");
        super.new(name);
    endfunction

    task body();
        pwm_write_seq wr;
        pwm_read_seq  rd;

        // --- Write PERIOD ---
        wr        = pwm_write_seq::type_id::create("wr_period");
        wr.addr   = PWM_ADDR_PERIOD;
        wr.data   = period_val;
        wr.start(get_sequencer());

        // --- Write DUTY ---
        wr        = pwm_write_seq::type_id::create("wr_duty");
        wr.addr   = PWM_ADDR_DUTY;
        wr.data   = duty_val;
        wr.start(get_sequencer());

        // --- Write CTRL: ENABLE=1, UPDATE=1 ---
        wr        = pwm_write_seq::type_id::create("wr_ctrl");
        wr.addr   = PWM_ADDR_CTRL;
        wr.data   = 32'h0000_0003;   // bit[0]=ENABLE, bit[1]=UPDATE
        wr.start(get_sequencer());

        // --- Read back PERIOD ---
        rd        = pwm_read_seq::type_id::create("rd_period");
        rd.addr   = PWM_ADDR_PERIOD;
        rd.start(get_sequencer());
        `uvm_info("CFG_SEQ", $sformatf("PERIOD readback = 0x%08h (expect 0x%08h)",
                  rd.rdata, period_val), UVM_MEDIUM)

        // --- Read back DUTY ---
        rd        = pwm_read_seq::type_id::create("rd_duty");
        rd.addr   = PWM_ADDR_DUTY;
        rd.start(get_sequencer());
        `uvm_info("CFG_SEQ", $sformatf("DUTY   readback = 0x%08h (expect 0x%08h)",
                  rd.rdata, duty_val), UVM_MEDIUM)

        // --- Read back CTRL (UPDATE bit self-clears, only ENABLE visible) ---
        rd        = pwm_read_seq::type_id::create("rd_ctrl");
        rd.addr   = PWM_ADDR_CTRL;
        rd.start(get_sequencer());
        `uvm_info("CFG_SEQ", $sformatf("CTRL   readback = 0x%08h (expect 0x00000001)",
                  rd.rdata), UVM_MEDIUM)

        // --- Read STATUS ---
        rd        = pwm_read_seq::type_id::create("rd_status");
        rd.addr   = PWM_ADDR_STATUS;
        rd.start(get_sequencer());
        `uvm_info("CFG_SEQ", $sformatf("STATUS readback = 0x%08h", rd.rdata), UVM_MEDIUM)

    endtask

endclass

// -----------------------------------------------------------------------------
// Randomised APB read / write stream
// -----------------------------------------------------------------------------
class pwm_rand_seq extends uvm_sequence #(pwm_seq_item);
    `uvm_object_utils(pwm_rand_seq)

    int unsigned num_items = 20;

    function new(string name = "pwm_rand_seq");
        super.new(name);
    endfunction

    task body();
        pwm_seq_item item;
        logic [3:0] addr_pool [4] = '{PWM_ADDR_PERIOD, PWM_ADDR_DUTY,
                                       PWM_ADDR_CTRL,   PWM_ADDR_STATUS};

        `uvm_info("RAND_SEQ",
            $sformatf("Starting %0d random APB transactions", num_items), UVM_MEDIUM)

        repeat (num_items) begin
            item = pwm_seq_item::type_id::create("item");
            start_item(item);

            // Manually randomise without requiring a sim licence
            item.direction = apb_dir_e'($urandom_range(0, 1));
            item.addr      = addr_pool[$urandom_range(0, 3)];
            item.wdata     = $urandom();

            finish_item(item);
        end

        `uvm_info("RAND_SEQ", "Random sequence complete", UVM_MEDIUM)
    endtask

endclass
