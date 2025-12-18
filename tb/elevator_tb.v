`timescale 1ns/1ps

module elevator_tb;

    reg clk;
    reg reset;

    // Requests for 4 floors
    reg [3:0] floor_req;       // Inside elevator panel
    reg [3:0] call_up;         // Floor Up buttons
    reg [3:0] call_down;       // Floor Down buttons

    wire [1:0] current_floor;
    wire door_open;
    wire motor_up;
    wire motor_down;

    // Instantiate DUT
    elevator_controller dut (
        .clk(clk),
        .reset(reset),
        .floor_req(floor_req),
        .call_up(call_up),
        .call_down(call_down),
        .current_floor(current_floor),
        .door_open(door_open),
        .motor_up(motor_up),
        .motor_down(motor_down)
    );

    // Clock generation
    always #5 clk = ~clk;

    // VCD dump
    initial begin
        $dumpfile("waveforms/dump.vcd");
        $dumpvars(0, elevator_tb);
    end

    // Main stimulus
    initial begin
        clk = 0;
        reset = 1;
        floor_req = 0;
        call_up = 0;
        call_down = 0;

        #20 reset = 0;

        // ----------------------------------------------------------
        // SCENARIO 1: Idle → Request from floor 1 to floor 3
        // ----------------------------------------------------------
        #50;
        $display("\n--- Scenario 1: Inside request 1 -> 3 ---");
        floor_req[2] = 1;    // Go to 3
        #500;
        floor_req = 0;

        // ----------------------------------------------------------
        // SCENARIO 2: Multiple UP direction stops (1 -> 4 with stop at 2 & 3)
        // ----------------------------------------------------------
        #100;
        $display("\n--- Scenario 2: Multi-up requests ---");
        call_up[0] = 1;   // Someone at floor 1 calls up
        call_up[1] = 1;   // Floor 2 wants to go up
        floor_req[3] = 1; // Inside elevator: go to 4
        #800;
        call_up = 0;
        floor_req = 0;

        // ----------------------------------------------------------
        // SCENARIO 3: Multiple DOWN direction stops (4 -> 1 with stops)
        // ----------------------------------------------------------
        #100;
        $display("\n--- Scenario 3: Multi-down requests ---");
        call_down[3] = 1; // Floor 4 wants down
        call_down[2] = 1; // Floor 3 wants down
        floor_req[0] = 1; // Inside elevator: go to 1
        #800;
        call_down = 0;
        floor_req = 0;

        // ----------------------------------------------------------
        // SCENARIO 4: Mixed requests (Up + Down at same time)
        // ----------------------------------------------------------
        #100;
        $display("\n--- Scenario 4: Mixed requests ---");
        call_up[1] = 1;     // Floor 2 wants UP
        call_down[3] = 1;   // Floor 4 wants DOWN
        floor_req[2] = 1;   // Inside: request floor 3
        #800;
        call_up = 0;
        call_down = 0;
        floor_req = 0;

        // ----------------------------------------------------------
        // SCENARIO 5: Request during movement
        // ----------------------------------------------------------
        #100;
        $display("\n--- Scenario 5: In‑flight new request ---");
        floor_req[3] = 1;   // Go to 4
        #200;
        call_down[2] = 1;   // While moving, floor 3 wants down
        #600;
        call_down = 0;
        floor_req = 0;

        // ----------------------------------------------------------
        // SCENARIO 6: Idle again
        // ----------------------------------------------------------
        #200;
        $display("\n--- Scenario 6: Final idle ---");

        #300;
        $finish;
    end

endmodule
