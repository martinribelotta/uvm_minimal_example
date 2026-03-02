// =============================================================================
// UVM Monitor – observes APB bus and broadcasts completed transactions
//
// EDUCATIONAL CONCEPT:
//   The Monitor is a passive observer that captures bus transactions
//   without interfering with or modifying protocol behavior.
//   It converts low-level hardware signals into high-level UVM objects.
//
// OPERATION:
//   1. Monitor the APB bus (without being active like Driver)
//   2. Detect completed transactions (when PSEL=1, PENABLE=1, PREADY=1)
//   3. Create pwm_seq_item objects with observed values
//   4. Send transactions via analysis_port (to Scoreboard, etc.)
//
// ANALYSIS PORT:
//   The analysis_port is a UVM "publish-subscribe" mechanism:
//   - Allows multiple subscribers to listen to transactions
//   - Requires no explicit knowledge of who receives them
//   - Decouples Monitor from Scoreboard (design pattern)
//   - Example: Scoreboard, coverage, logging, etc. can subscribe simultaneously
//
// CAPTURE TIMING:
//   We wait #1 ns after posedge to allow Driver non-blocking assignments
//   to resolve, avoiding "race conditions" in simulation.
//
// PROPAGATION TO SCOREBOARD:
//   Observed transactions are sent to Scoreboard's analysis_export
//   via ap.write(trans). Scoreboard updates its reference model
//   (for writes) or verifies values (for reads).
// =============================================================================
class pwm_monitor extends uvm_monitor;
    `uvm_component_utils(pwm_monitor)

    virtual pwm_if vif;

    // Analysis port to scoreboard / subscribers
    uvm_analysis_port #(pwm_seq_item) ap;

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        ap = new("ap", this);
        if (!uvm_config_db #(virtual pwm_if)::get(this, "", "vif", vif))
            `uvm_fatal("CFG", "pwm_monitor: virtual interface 'vif' not found in config_db")
    endfunction

    task run_phase(uvm_phase phase);
        pwm_seq_item trans;

        // Wait for reset to de-assert
        wait (vif.rst_ni === 1'b1);
        @(posedge vif.clk_i);

        forever begin
            @(posedge vif.clk_i);
            #1;   // let NBA assignments settle

            // Detect a completed APB transfer
            if (vif.psel_i && vif.penable_i && vif.pready_o) begin
                trans           = pwm_seq_item::type_id::create("trans");
                trans.direction = vif.pwrite_i ? APB_WRITE : APB_READ;
                trans.addr      = vif.paddr_i;
                trans.wdata     = vif.pwdata_i;
                trans.rdata     = vif.prdata_o;

                `uvm_info("MON", trans.convert2string(), UVM_HIGH)
                ap.write(trans);
            end
        end
    endtask

endclass
