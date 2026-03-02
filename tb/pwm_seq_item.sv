// =============================================================================
// UVM Sequence Item – APB transaction to/from the PWM DUT
//
// EDUCATIONAL CONCEPT:
//   In UVM, the Sequence Item is the object that represents an individual
//   transaction in the communication protocol (in this case APB).
//   It defines the data exchanged between the testbench and the DUT.
//
// PURPOSE:
//   - Encapsulate APB transaction information (read or write)
//   - Enable randomization and constraints for automated stimulus
//   - Be processed by the Driver (converts to hardware signals)
//   - Be observed by the Monitor (converts signals to transactions)
//
// FIELDS:
//   - direction: APB_READ or APB_WRITE (enum defined in pwm_pkg)
//   - addr: register address (0x0, 0x4, 0x8, 0xC)
//   - wdata: data to write (only used in WRITE transactions)
//   - rdata: data read (only used in READ transactions, filled by Driver)
//
// UVM FACTORY REGISTRATION:
//   The macros `uvm_object_utils_*` enable:
//   - Automatic object creation via factory (no explicit new required)
//   - Automatic serialization for printing and comparison
//   - Automatic generation of copy(), compare(), etc. methods
// =============================================================================
class pwm_seq_item extends uvm_sequence_item;

    // -------------------------------------------------------------------------
    // Fields
    // -------------------------------------------------------------------------
    rand apb_dir_e  direction;    // APB_READ | APB_WRITE  (typedef in pkg)
    rand logic [3:0]  addr;       // byte address: 0x0, 0x4, 0x8, 0xC
    rand logic [31:0] wdata;      // write payload
         logic [31:0] rdata;      // read response – filled by driver

    // -------------------------------------------------------------------------
    // Constraints
    // -------------------------------------------------------------------------
    // Only address the four defined registers
    constraint valid_addr_c {
        addr inside {PWM_ADDR_PERIOD, PWM_ADDR_DUTY,
                     PWM_ADDR_CTRL,   PWM_ADDR_STATUS};
    }

    // -------------------------------------------------------------------------
    // UVM factory + field automation
    // -------------------------------------------------------------------------
    `uvm_object_utils_begin(pwm_seq_item)
        `uvm_field_enum(apb_dir_e, direction, UVM_ALL_ON)
        `uvm_field_int(addr,  UVM_ALL_ON)
        `uvm_field_int(wdata, UVM_ALL_ON)
        `uvm_field_int(rdata, UVM_ALL_ON)
    `uvm_object_utils_end

    function new(string name = "pwm_seq_item");
        super.new(name);
    endfunction

    function string convert2string();
        if (direction == APB_WRITE)
            return $sformatf("WRITE addr=0x%01h wdata=0x%08h", addr, wdata);
        else
            return $sformatf("READ  addr=0x%01h rdata=0x%08h", addr, rdata);
    endfunction

endclass
