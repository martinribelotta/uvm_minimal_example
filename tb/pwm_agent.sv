// =============================================================================
// UVM Agent – packages driver, monitor and sequencer for the PWM APB bus
//
// EDUCATIONAL CONCEPT:
//   The Agent is a container that groups necessary components for
//   communication with a specific protocol (in this case APB).
//   Can be active (contains Driver) or passive (Monitor only).
//
// COMPONENTS:
//   - drv (Driver):     Converts transactions to signals (ACTIVE)
//   - mon (Monitor):    Capture signals → transactions (ALWAYS)
//   - seqr (Sequencer): Distribute transactions from testbench to Driver (ACTIVE)
//
// OPERATION MODES:
//   - ACTIVE (UVM_ACTIVE): Driver + Sequencer act on the bus
//   - PASSIVE (UVM_PASSIVE): Monitor only observes (no stimulus generation)
//
// FACTORY PATTERN:
//   - If UVM_ACTIVE: instantiate Driver + Sequencer
//   - If UVM_PASSIVE: instantiate Monitor only
//   - This allows reusing the same Agent for different roles
//
// CONNECTIONS (Connect Phase):
//   Sequencer sends transactions to Driver via seq_item_port,
//   creating a communication chain:
//   Sequence → Sequencer → Driver → Interface → DUT
//
// ANALYSIS:
//   Monitor sends analysis to Scoreboard via analysis_port,
//   completing the observation flow:
//   DUT → Interface → Monitor → Scoreboard (verification)
// =============================================================================
class pwm_agent extends uvm_agent;
    `uvm_component_utils(pwm_agent)

    pwm_driver                    drv;
    pwm_monitor                   mon;
    uvm_sequencer #(pwm_seq_item) seqr;

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        mon = pwm_monitor::type_id::create("mon", this);
        if (get_is_active() == UVM_ACTIVE) begin
            drv  = pwm_driver::type_id::create("drv", this);
            seqr = uvm_sequencer #(pwm_seq_item)::type_id::create("seqr", this);
        end
    endfunction

    function void connect_phase(uvm_phase phase);
        if (get_is_active() == UVM_ACTIVE)
            drv.seq_item_port.connect(seqr.seq_item_export);
    endfunction

endclass
