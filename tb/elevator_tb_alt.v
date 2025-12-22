`timescale 1ns/1ps

module elevator_tb_alt;

    reg clk;
    reg reset;
    reg [3:0] floor_req;
    reg [3:0] call_up;
    reg [3:0] call_down;

    wire [1:0] current_floor;
    wire door_open;
    wire motor_up;
    wire motor_down;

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

    always #5 clk = ~clk;

    // Compute direction string and queue bits
    reg [3:0] queue;
    reg [63:0] dir_str;

    always @(*) begin
        queue = floor_req | call_up | call_down;
        if (motor_up)
            dir_str = "UP";
        else if (motor_down)
            dir_str = "DOWN";
        else
            dir_str = "IDLE";
    end

    // Output table header and rows
    initial begin
        clk = 0;
        reset = 1;
        floor_req = 0;
        call_up = 0;
        call_down = 0;

        #10 reset = 0;

        // Print header
        $display("t        | F | dir  | move | door | queue");
        $display("---------|---|------|------|------|------");

        // Scenario: request F4 from ground, then pickup at F3 for F1
        #50;
        floor_req[3] = 1;  // Request Floor 4

        #200;
        call_down[2] = 1;  // Floor 3 DOWN call

        // Board at F3 and request F1
        wait (door_open && current_floor == 2'd2);
        floor_req[0] = 1;

        // Run for a while then finish
        #6000;
        $finish;
    end

    // Log on each clock tick
    always @(posedge clk) begin
        $display("%0t | %0d | %-4s | %1d    | %1d    | %04b",
                 $time, (current_floor + 1), dir_str, (motor_up | motor_down), door_open, queue);
    end

endmodule
