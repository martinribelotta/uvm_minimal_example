// =============================================================================
// UVM Driver – drives APB transactions onto the PWM interface
//
// EDUCATIONAL CONCEPT:
//   The Driver is responsible for converting high-level transactions
//   (UVM_Sequence_Item objects) into concrete hardware signals.
//   It is the bridge between verification logic and the physical protocol.
//
// OPERATION:
//   1. Wait for transactions from Sequencer (via seq_item_port)
//   2. Implement APB protocol (SETUP → ACCESS → IDLE)
//   3. For reads: capture PRDATA and return it in the transaction
//   4. Use non-blocking assignments so DUT sees changes at posedge
//
// APB 2-PHASE PROTOCOL (zero wait-state):
//   - SETUP phase (1 clock):  PSEL=1, PENABLE=0 → addresses and control ready
//   - ACCESS phase (1 clock): PENABLE=1 → DUT samples at posedge
//   - IDLE:                   PSEL=0, PENABLE=0 → wait for next transaction
//
// TIMING DETAIL:
//   Although we use non-blocking (<=), the DUT sees changes at the next
//   posedge because NBA are evaluated after clock events.
//   This simulates real hardware latency and is compatible with APB zero-wait.
//
// DATA READ:
//   PRDATA is combinational in the DUT, so it stabilizes almost
//   immediately. We wait 1 ns before sampling to allow
//   DUT non-blocking assignments to resolve.
// =============================================================================
class pwm_driver extends uvm_driver #(pwm_seq_item);
    `uvm_component_utils(pwm_driver)

    virtual pwm_if vif;

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if (!uvm_config_db #(virtual pwm_if)::get(this, "", "vif", vif))
            `uvm_fatal("CFG", "pwm_driver: virtual interface 'vif' not found in config_db")
    endfunction

    task run_phase(uvm_phase phase);
        pwm_seq_item req;

        // De-assert bus to idle
        vif.psel_i    <= 1'b0;
        vif.penable_i <= 1'b0;
        vif.pwrite_i  <= 1'b0;
        vif.paddr_i   <= 4'h0;
        vif.pwdata_i  <= 32'h0;

        // Wait for reset to de-assert
        wait (vif.rst_ni === 1'b1);
        @(posedge vif.clk_i);

        forever begin
            seq_item_port.get_next_item(req);
            drive_apb(req);
            seq_item_port.item_done();
        end
    endtask

    // -------------------------------------------------------------------------
    // drive_apb – execute one complete APB transfer
    // -------------------------------------------------------------------------
    task drive_apb(pwm_seq_item req);

        // --- SETUP phase: present address / control signals ---
        @(posedge vif.clk_i);
        vif.psel_i    <= 1'b1;
        vif.penable_i <= 1'b0;
        vif.pwrite_i  <= (req.direction == APB_WRITE);
        vif.paddr_i   <= req.addr;
        vif.pwdata_i  <= req.wdata;

        // --- ACCESS phase: assert PENABLE ---
        @(posedge vif.clk_i);
        vif.penable_i <= 1'b1;

        // --- Transfer complete when PREADY sampled high (always 1 in DUT) ---
        @(posedge vif.clk_i);

        // Capture read data (PRDATA is combinational; give 1 ns to settle)
        if (req.direction == APB_READ) begin
            #1;
            req.rdata = vif.prdata_o;
        end

        `uvm_info("DRV", req.convert2string(), UVM_HIGH)

        // --- IDLE: de-assert PSEL ---
        vif.psel_i    <= 1'b0;
        vif.penable_i <= 1'b0;
        vif.pwrite_i  <= 1'b0;

    endtask

endclass
