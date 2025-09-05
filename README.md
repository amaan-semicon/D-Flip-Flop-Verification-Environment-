# SystemVerilog D Flip-Flop Verification Project

This project provides a simple synthesizable D Flip-Flop (DFF) design along with a complete, class-based SystemVerilog testbench to verify its functionality. It serves as a practical example of standard verification methodologies used in the industry. 🧑‍💻

---

## 📝 Overview

The core of this project is to demonstrate a structured verification environment that generates random stimulus, drives it to the DUT, monitors the output, and checks for correctness. The testbench is reusable and scalable.

### Key Features
* **RTL Design**: A simple D Flip-Flop with a synchronous reset.
* **Class-Based Testbench**: Utilizes SystemVerilog classes for modular and reusable components.
* **Randomization**: The generator creates random input stimulus.
* **Component Communication**: Uses SystemVerilog mailboxes for communication between components.
* **Self-Checking**: The scoreboard automatically compares DUT output against a reference model.



---

## 📂 File Structure

The project is organized into the following files:

* `dff.sv`: Contains the synthesizable Verilog code for the D Flip-Flop (the **D**evice **U**nder **T**est).
* `tb.sv`: Contains the entire SystemVerilog testbench, including:
    * `diff_if`: The interface that connects the testbench to the DUT.
    * Verification components (Transaction, Generator, Driver, Monitor, Scoreboard, Environment).
    * The top-level module (`tb`) that instantiates the DUT, interface, and environment.

---

## 🏗️ Testbench Architecture

The verification environment follows a standard, layered architecture:

* **Transaction Class**: Defines the data packet that is randomized and sent through the testbench. For this project, it contains `din` and `dout`.

* **Generator**: Creates and randomizes transaction objects to generate stimulus. It sends these transactions to both the driver and the scoreboard.

* **Driver**: Receives transactions from the generator and drives the physical signals to the DUT through the virtual interface.

* **Monitor**: Samples the DUT's output signals through the virtual interface, converts them into transactions, and sends them to the scoreboard.

* **Scoreboard**: The "brain" of the testbench. It receives reference transactions from the generator and actual output transactions from the monitor. It compares them to check for correctness and reports `PASS` or `FAIL` status.

* **Environment**: The top-level container that instantiates and connects all the verification components (generator, driver, monitor, scoreboard) and mailboxes.

* **Interface**: A bundle of wires (`clk`, `rst`, `din`, `dout`) that connects the testbench to the DUT, avoiding long port lists and providing a single point of connection.

---

## 🚀 How to Run

To run the simulation, you will need a SystemVerilog simulator (like Synopsys VCS, Cadence Xcelium, Mentor Questa/ModelSim, or an open-source tool like Icarus Verilog).

1.  **Compile and Elaborate**:
    Compile the DUT and testbench files. The command might vary slightly based on your simulator.

    ```sh
    # Example for Synopsys VCS
    vcs -sverilog +v2k dff.sv tb.sv -o simv

    # Example for Cadence Xcelium
    xrun -sv dff.sv tb.sv
    ```

2.  **Run the Simulation**:
    Execute the compiled simulation object.

    ```sh
    ./simv
    ```

3.  **Check the Output**:
    The simulation log will print the status of the test. Look for the `[SCO] : DATA MATCHED` messages. A successful run will not have any mismatch messages.

    ```
    [GEN] : DIN : 1 DOUT : x
    [DRV] : DIN : 1 DOUT : x
    [MON] : DIN : x DOUT : 1
    [SCO] : DIN : x DOUT : 1
    [REF] : DIN : 1 DOUT : x
    [SCO] : DATA MATCHED
    ...
    ```

4.  **View Waveforms**:
    The simulation will generate a waveform file named `dump.vcd`. You can open this file with a waveform viewer like GTKWave to visualize the signal activity.
