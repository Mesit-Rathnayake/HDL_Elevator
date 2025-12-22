`timescale 1ns/1ps

module elevator_tb_simple;

    reg clk;
    reg reset;

    reg [3:0] floor_req;   // Inside elevator panel
    reg [3:0] call_up;     // Floor Up buttons
    reg [3:0] call_down;   // Floor Down buttons

    wire [1:0] current_floor;
    wire door_open;
    wire motor_up;
    wire motor_down;

    // DUT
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

    // Clock
    always #5 clk = ~clk;

    // VCD dump (optional)
    initial begin
        $dumpfile("waveforms/dump.vcd");
        $dumpvars(0, elevator_tb_simple);
    end

    // Minimal, clear logging
    reg [1:0] prev_floor;
    reg prev_door_open;

    function integer floor_num;
        input [1:0] fl;
        begin
            case (fl)
                2'b00: floor_num = 1;
                2'b01: floor_num = 2;
                2'b10: floor_num = 3;
                2'b11: floor_num = 4;
                default: floor_num = -1;
            endcase
        end
    endfunction

    always @(posedge clk) begin
        if (current_floor !== prev_floor) begin
            $display("[t=%0t] Arrived: Floor %0d", $time, floor_num(current_floor));
        end
        if (door_open !== prev_door_open) begin
            if (door_open)
                $display("[t=%0t] Door: OPEN (Floor %0d)", $time, floor_num(current_floor));
            else
                $display("[t=%0t] Door: CLOSE (Floor %0d)", $time, floor_num(current_floor));
        end
        prev_floor <= current_floor;
        prev_door_open <= door_open;
    end

    // Stimulus: only two simple scenarios
    initial begin
        // Init
        clk = 0; reset = 1; floor_req = 0; call_up = 0; call_down = 0;
        #20 reset = 0;

        // Scenario 1: From Ground to Top
        #50;
        $display("\n=== Scenario 1: Ground passenger selects Floor 4 ===");
        floor_req[3] = 1;   // request F4

        // Scenario 2: Pickup at Floor 3 going down, then to Floor 1
        // Press DOWN at Floor 3 while cab is going up; passenger boards at F3, then selects F1.
        #200;
        $display("\n=== Scenario 2: Floor 3 DOWN, then inside selects Floor 1 ===");
        call_down[2] = 1;   // Floor 3 down hall call

        // Let it run a bit, then stop
        #7000;
        $finish;
    end

    // After it is served at F3 (door opens), simulate passenger pressing F1 inside
    initial begin
        wait (door_open && current_floor == 2'd2); // floor 3
        $display("[t=%0t] Passenger boards at F3, selects F1", $time);
        floor_req[0] = 1; // request F1
        #100; // hold briefly
    end

endmodule
