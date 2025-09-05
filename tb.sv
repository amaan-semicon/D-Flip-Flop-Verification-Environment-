`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 05.09.2025 17:20:14
// Design Name: 
// Module Name: tb
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////////////
//
//   SystemVerilog Testbench for a simple D Flip-Flop (DFF)
//
//   Description: This testbench demonstrates a standard, class-based verification
//   environment. It includes a generator, driver, monitor, and scoreboard
//   to verify the functionality of a DFF DUT.
//
//   Author: [Your Name/Handle]
//   GitHub: [Your GitHub Profile URL]
//
//////////////////////////////////////////////////////////////////////////////////


// Defines the data packet (transaction) to be sent through the testbench.
class transaction;
    // 'rand' keyword marks this variable for randomization.
    rand bit din; 
    
    // This variable will hold the monitored output from the DUT.
    bit dout;

    // Function to create a deep copy of the transaction object.
    // This is crucial to prevent different components from sharing the same object handle.
    function transaction copy();
        copy = new();
        copy.din = this.din;
        copy.dout = this.dout;
    endfunction

    // Utility function for printing transaction contents.
    function void display(string tag);
        $display("[%0s] : DIN : %0b DOUT : %0b",tag,din,dout);
    endfunction
endclass

//-------------------------------------------------------------

// Generates randomized stimulus (transactions) and sends them to the driver and scoreboard.
class generator;
    // Local transaction handle for randomization.
    transaction tr;
    
    // Mailboxes for sending transactions to other components.
    mailbox #(transaction) mbx;      // To Driver
    mailbox #(transaction) mbxref;   // To Scoreboard (for reference)
    
    // Events for synchronizing with the scoreboard.
    event sconext; // Waits for this event from scoreboard before generating next item.
    event done;    // Triggered when all transactions are generated.
    
    // Number of transactions to generate.
    int count;

    // Constructor: Initializes mailboxes and creates a prototype transaction object.
    function new(mailbox #(transaction) mbx, mailbox #(transaction) mbxref);
        this.mbx = mbx;
        this.mbxref = mbxref;
        this.tr = new();
    endfunction

    // Main task to generate and send transactions.
    task run();
        repeat(count) begin
            // Randomize the local transaction object.
            assert(tr.randomize()) else $error("[GEN] : RANDOMIZATION FAILED");
            
            // Send a *copy* of the transaction to the mailboxes.
            mbx.put(tr.copy());
            mbxref.put(tr.copy());
            
            tr.display("GEN");
            
            // Wait for the scoreboard to signal it's ready for the next transaction.
            @(sconext);
        end
        // Signal that generation is complete.
        ->done;
    endtask
endclass

//-------------------------------------------------------------

// Drives the DUT's input signals based on transactions received from the generator.
class driver;
    transaction tr;
    mailbox #(transaction) mbx;
    
    // A virtual interface provides a handle to the actual hardware interface.
    virtual diff_if vif;

    // Constructor: Initializes the mailbox.
    function new(mailbox #(transaction) mbx);
        this.mbx = mbx;
    endfunction

    // Task to perform the initial reset sequence on the DUT.
    task reset();
        vif.rst <= 1'b1;
        repeat(5) @(posedge vif.clk);
        vif.rst <= 1'b0;
        @(posedge vif.clk);
        $display("[DRV] : RESET DONE");
    endtask

    // Main task to get transactions and drive the DUT.
    task run();
        forever begin
            // Blocking 'get' call waits for a transaction from the generator.
            mbx.get(tr);
            
            // Drive DUT signals.
            vif.din <= tr.din;
            @(posedge vif.clk);
            tr.display("DRV");
            
            // Return input to a default state.
            vif.din <= 1'b0;
            @(posedge vif.clk);
        end
    endtask
endclass

//-------------------------------------------------------------

// Monitors the DUT's output signals and sends them to the scoreboard.
class monitor;
    transaction tr;
    mailbox #(transaction) mbx;
    virtual diff_if vif;

    // Constructor: Initializes the mailbox.
    function new(mailbox #(transaction) mbx);
        this.mbx = mbx;
    endfunction

    // Main task to sample DUT outputs and send them for checking.
    task run();
        forever begin
            // CRITICAL: A new transaction is created for each item monitored.
            // This prevents the "handle sharing" bug where the scoreboard would
            // only see the most recent value.
            tr = new(); 
            
            // Wait for the appropriate time to sample the output.
            repeat(2)@(posedge vif.clk);
            
            // Sample the output signal and send the transaction to the scoreboard.
            tr.dout = vif.dout;
            mbx.put(tr);
            tr.display("MON");
        end
    endtask
endclass

//-------------------------------------------------------------

// Compares transactions from the monitor (actual results) with transactions
// from the generator (expected results).
class scoreboard;
    transaction tr;     // From Monitor
    transaction trref;  // From Generator (Reference)
    
    mailbox #(transaction) mbx;
    mailbox #(transaction) mbxref;
    
    // Event to signal the generator to send the next item.
    event sconext;

    // Constructor: Initializes mailboxes.
    function new(mailbox #(transaction) mbx, mailbox #(transaction) mbxref);
        this.mbx = mbx;
        this.mbxref = mbxref;
    endfunction

    // Main task to get transactions and compare them.
    task run();
        forever begin
            // Wait for transactions from both the monitor and generator.
            mbx.get(tr);
            mbxref.get(trref);
            
            tr.display("SCO");
            trref.display("REF");
            
            // The core verification check. For a DFF, output should equal the previous input.
            if(tr.dout == trref.din)
                $display("[SCO] : DATA MATCHED");
            else
                $display("[SCO] : <<<<<<<<< DATA MISMATCH >>>>>>>>>");
            
            // Trigger the event to unblock the generator.
            ->sconext;
        end
    endtask
endclass

//-------------------------------------------------------------

// Top-level environment class that instantiates and connects all testbench components.
class environment;
    generator  gen;
    driver     drv;
    monitor    mon;
    scoreboard sco;
    
    // Event used for synchronization between generator and scoreboard.
    event next;
    
    // Mailboxes for component communication.
    mailbox #(transaction) gdmbx;    // Generator <-> Driver
    mailbox #(transaction) msmbx;    // Monitor <-> Scoreboard
    mailbox #(transaction) mbxref;   // Generator <-> Scoreboard
    
    virtual diff_if vif;

    // Constructor: Builds the entire testbench structure.
    function new(virtual diff_if vif);
        // Create mailboxes.
        gdmbx  = new();
        mbxref = new();
        msmbx  = new();
        
        // Instantiate components and connect them with mailboxes.
        gen = new(gdmbx, mbxref);
        drv = new(gdmbx);
        mon = new(msmbx);
        sco = new(msmbx,mbxref);
        
        // Connect the virtual interface to components that interact with the DUT.
        this.vif = vif;
        drv.vif  = this.vif;
        mon.vif  = this.vif;
        
        // Connect the synchronization event.
        gen.sconext = next;
        sco.sconext = next;
    endfunction

    // Pre-test phase: Actions to perform before the main test, like reset.
    task pre_test();
        drv.reset();
    endtask

    // Main test phase: Run all component tasks in parallel.
    task test();
        // 'fork...join_none' starts all tasks concurrently and does not block.
        fork
            gen.run();
            drv.run();
            mon.run();
            sco.run();
        join_none
    endtask

    // Post-test phase: Actions after the test completes.
    task post_test();
        // Wait for the generator to finish sending all transactions.
        wait(gen.done.triggered);
        
        // Add a small delay to ensure the final transaction has time to be
        // processed by the DUT, monitor, and scoreboard before ending the simulation.
        #100;
        
        $finish();
    endtask

    // Main execution sequence for the environment.
    task run();
        pre_test();
        test();
        post_test();
    endtask
endclass

//-------------------------------------------------------------

// The top-level Verilog module that instantiates the DUT and the testbench.
module tb;
    // Instantiate the interface.
    diff_if vif();
    
    // Instantiate the Device Under Test (DUT).
    // This uses implicit port connection, assuming DUT ports match interface signal names.
    dff dut (vif); 

    // Generate the clock signal.
    initial begin
        vif.clk <= 0;
    end
    always #10 vif.clk <= ~vif.clk;

    // Instantiate the environment.
    environment env;

    // Main simulation block.
    initial begin
        // Create the environment and connect it to the interface.
        env = new(vif);
        
        // Set the number of transactions for this test run.
        env.gen.count = 30;
        
        // Start the testbench execution.
        env.run();
    end

    // Block for enabling waveform dumping.
    initial begin
        $dumpfile("dump.vcd");
        $dumpvars();
    end
endmodule