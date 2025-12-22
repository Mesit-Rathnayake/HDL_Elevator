`timescale 1ns/1ps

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

    // ----------------------------------------------------------
    // User-friendly logging (console + files)
    // ----------------------------------------------------------
    integer log_txt, log_csv;
    integer i; // loop variable for pretty printing
    reg [1:0] prev_floor;
    reg       prev_door_open;
    reg       prev_motor_up;
    reg       prev_motor_down;
    reg [3:0] prev_floor_req;
    reg [3:0] prev_call_up;
    reg [3:0] prev_call_down;
    integer   doors_opened, moves_up_count, moves_down_count, floors_visited_count;
    integer   fn, fn2, fn3; // scratch integers for labeled printing

    // Helper: convert 2-bit floor index to human label 1..4; -1 means unknown
    function integer floor_num;
        input [1:0] fl;
        begin
            casez (fl)
                2'b00: floor_num = 1;
                2'b01: floor_num = 2;
                2'b10: floor_num = 3;
                2'b11: floor_num = 4;
                default: floor_num = -1;
            endcase
        end
    endfunction

    // Open log files and initialize previous values
    initial begin
        log_txt = $fopen("reports/run_log.txt", "w");
        log_csv = $fopen("reports/run_log.csv", "w");
        $fwrite(log_txt, "Elevator Simulation Log\n");
        $fwrite(log_txt, "=================================\n\n");
        $fwrite(log_csv, "time_ns,current_floor,door_open,motor_up,motor_down,floor_req,call_up,call_down\n");

        prev_floor      = 0;
        prev_door_open  = 0;
        prev_motor_up   = 0;
        prev_motor_down = 0;
        prev_floor_req  = 0;
        prev_call_up    = 0;
        prev_call_down  = 0;

        doors_opened = 0;
        moves_up_count = 0;
        moves_down_count = 0;
        floors_visited_count = 0;
    end

    // Write a CSV line every clock edge (easy to plot later)
    always @(posedge clk) begin
        // Write floor number as 1-4 for readability in CSV
        $fwrite(log_csv, "%0t,%0d,%0d,%0d,%0d,%04b,%04b,%04b\n",
                $time, (current_floor + 1), door_open, motor_up, motor_down,
                floor_req, call_up, call_down);
    end

    // Event-based, human-readable messages
    always @(posedge clk) begin
        // New requests appeared
        if (floor_req !== prev_floor_req || call_up !== prev_call_up || call_down !== prev_call_down) begin
            // Inside requests list
            if (floor_req !== prev_floor_req) begin
                $write("[t=%0t] Inside requests: ", $time);
                $fwrite(log_txt, "[t=%0t] Inside requests: ", $time);
                for (i = 0; i < 4; i = i + 1) begin
                    if (floor_req[i]) begin
                        $write("F%0d ", i+1);
                        $fwrite(log_txt, "F%0d ", i+1);
                    end
                end
                if (floor_req == 4'b0000) begin
                    $write("none");
                    $fwrite(log_txt, "none");
                end
                $write("\n");
                $fwrite(log_txt, "\n");
            end
            // Floor UP calls list
            if (call_up !== prev_call_up) begin
                $write("[t=%0t] Floor UP calls: ", $time);
                $fwrite(log_txt, "[t=%0t] Floor UP calls: ", $time);
                for (i = 0; i < 4; i = i + 1) begin
                    if (call_up[i]) begin
                        $write("F%0d ", i+1);
                        $fwrite(log_txt, "F%0d ", i+1);
                    end
                end
                if (call_up == 4'b0000) begin
                    $write("none");
                    $fwrite(log_txt, "none");
                end
                $write("\n");
                $fwrite(log_txt, "\n");
            end
            // Floor DOWN calls list
            if (call_down !== prev_call_down) begin
                $write("[t=%0t] Floor DOWN calls: ", $time);
                $fwrite(log_txt, "[t=%0t] Floor DOWN calls: ", $time);
                for (i = 0; i < 4; i = i + 1) begin
                    if (call_down[i]) begin
                        $write("F%0d ", i+1);
                        $fwrite(log_txt, "F%0d ", i+1);
                    end
                end
                if (call_down == 4'b0000) begin
                    $write("none");
                    $fwrite(log_txt, "none");
                end
                $write("\n");
                $fwrite(log_txt, "\n");
            end
        end

        // Movement start/stop
        if (motor_up !== prev_motor_up || motor_down !== prev_motor_down) begin
            if (motor_up && !prev_motor_up) begin
                $display("[t=%0t] Moving UP", $time);
                $fwrite(log_txt, "[t=%0t] Moving UP\n", $time);
                moves_up_count = moves_up_count + 1;
            end
            if (motor_down && !prev_motor_down) begin
                $display("[t=%0t] Moving DOWN", $time);
                $fwrite(log_txt, "[t=%0t] Moving DOWN\n", $time);
                moves_down_count = moves_down_count + 1;
            end
            if (!motor_up && !motor_down && (prev_motor_up || prev_motor_down)) begin
                $display("[t=%0t] Stopped", $time);
                $fwrite(log_txt, "[t=%0t] Stopped\n", $time);
            end
        end

        // Floor change
        if (current_floor !== prev_floor) begin
            fn = floor_num(current_floor);
            floors_visited_count = floors_visited_count + 1;
            if (fn < 0) begin
                $display("[t=%0t] Arrived at floor ?", $time);
                $fwrite(log_txt, "[t=%0t] Arrived at floor ?\n", $time);
            end else begin
                $display("[t=%0t] Arrived at Floor %0d", $time, fn);
                $fwrite(log_txt, "[t=%0t] Arrived at Floor %0d\n", $time, fn);
            end
        end

        // Door events
        if (door_open !== prev_door_open) begin
            if (door_open) begin
                fn2 = floor_num(current_floor);
                doors_opened = doors_opened + 1;
                if (fn2 < 0) begin
                    $display("[t=%0t] Door OPEN at Floor ?", $time);
                    $fwrite(log_txt, "[t=%0t] Door OPEN at Floor ?\n", $time);
                end else begin
                    $display("[t=%0t] Door OPEN at Floor %0d", $time, fn2);
                    $fwrite(log_txt, "[t=%0t] Door OPEN at Floor %0d\n", $time, fn2);
                end
            end else begin
                fn3 = floor_num(current_floor);
                if (fn3 < 0) begin
                    $display("[t=%0t] Door CLOSE at Floor ?", $time);
                    $fwrite(log_txt, "[t=%0t] Door CLOSE at Floor ?\n", $time);
                end else begin
                    $display("[t=%0t] Door CLOSE at Floor %0d", $time, fn3);
                    $fwrite(log_txt, "[t=%0t] Door CLOSE at Floor %0d\n", $time, fn3);
                end
            end
        end

        // Update previous values
        prev_floor      <= current_floor;
        prev_door_open  <= door_open;
        prev_motor_up   <= motor_up;
        prev_motor_down <= motor_down;
        prev_floor_req  <= floor_req;
        prev_call_up    <= call_up;
        prev_call_down  <= call_down;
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
        // SCENARIO A: Ground (Floor 1) passenger requests Top (Floor 4)
        // ----------------------------------------------------------
        #50;
        $display("\n--- Scenario A: Ground passenger requests Top (F4) ---");
        $fwrite(log_txt, "\n--- Scenario A: Ground passenger requests Top (F4) ---\n");
        floor_req[3] = 1;    // Inside elevator: go to Floor 4

        // ----------------------------------------------------------
        // SCENARIO B: While going up, Floor 3 presses DOWN and
        //             wants to go to Ground (Floor 1).
        //             Elevator must finish A first, then serve B on the way down.
        // ----------------------------------------------------------
        #200;
        $display("\n--- Scenario B: F3 presses DOWN; will board at F3 ---");
        $fwrite(log_txt, "\n--- Scenario B: F3 presses DOWN; will board at F3 ---\\n");
        call_down[2] = 1;   // Call at Floor 3 to go down

        // Let system run long enough to reach top, reverse, stop at F3, then go to Ground
        #2500;
        // Clear pressed buttons (they should be cleared by controller when served, but we ensure cleanup)
        floor_req = 0;
        call_down = 0;

        // ----------------------------------------------------------
        // SCENARIO C: Multi-stop UP (request Floor 2 and Floor 4)
        // Expectation: Move up, stop at Floor 2, then continue to Floor 4
        // ----------------------------------------------------------
        #300;
        $display("\n--- Scenario C: Multi-stop UP (F2 & F4) ---");
        $fwrite(log_txt, "\n--- Scenario C: Multi-stop UP (F2 & F4) ---\n");
        floor_req[1] = 1; // F2
        floor_req[3] = 1; // F4
        #2500;
        floor_req = 0;

        // ----------------------------------------------------------
        // SCENARIO D: Multi-stop DOWN (calls at F4 & F2, go to Ground)
        // Expectation: When going down, stop at higher-down floor first
        // ----------------------------------------------------------
        #300;
        $display("\n--- Scenario D: Multi-stop DOWN (F4 & F2 -> Ground) ---");
        $fwrite(log_txt, "\n--- Scenario D: Multi-stop DOWN (F4 & F2 -> Ground) ---\n");
        call_down[3] = 1; // F4 down call
        call_down[1] = 1; // F2 down call
        floor_req[0] = 1; // Ground destination inside panel
        #3000;
        call_down = 0;
        floor_req = 0;

        // ----------------------------------------------------------
        // SCENARIO E: Mixed calls (F2 UP, F4 DOWN, inside F3)
        // Expectation: Demonstrate direction choice and servicing
        // ----------------------------------------------------------
        #300;
        $display("\n--- Scenario E: Mixed (F2 UP, F4 DOWN, inside F3) ---");
        $fwrite(log_txt, "\n--- Scenario E: Mixed (F2 UP, F4 DOWN, inside F3) ---\n");
        call_up[1] = 1;     // F2 up
        call_down[3] = 1;   // F4 down
        floor_req[2] = 1;   // inside F3
        #3000;
        call_up = 0;
        call_down = 0;
        floor_req = 0;

        // ----------------------------------------------------------
        // SCENARIO F: Idle behavior (no requests)
        // Expectation: Elevator remains stopped with doors closed
        // ----------------------------------------------------------
        #500;
        $display("\n--- Scenario F: Idle (no requests) ---");
        $fwrite(log_txt, "\n--- Scenario F: Idle (no requests) ---\n");

        // Wrap up
        #500;
        // Summary + close logs
        $fwrite(log_txt, "\nSummary:\n");
        $fwrite(log_txt, "  Floors visited (steps): %0d\n", floors_visited_count);
        $fwrite(log_txt, "  Doors opened: %0d\n", doors_opened);
        $fwrite(log_txt, "  Moves UP: %0d\n", moves_up_count);
        $fwrite(log_txt, "  Moves DOWN: %0d\n", moves_down_count);
        $fclose(log_txt);
        $fclose(log_csv);
        $finish;
    end

        // Scenario B continuation: when elevator stops at Floor 3 (door opens),
        // simulate passenger boarding and selecting Ground (F1) inside panel.
        initial begin
            // Wait until door opens at Floor 3
            wait (door_open && current_floor == 2'd2);
            $display("\n--- Scenario B: Passenger at F3 boards, requests Ground (F1) ---");
            $fwrite(log_txt, "\n--- Scenario B: Passenger at F3 boards, requests Ground (F1) ---\n");
            floor_req[0] = 1;   // Now request Ground
            #200;               // keep pressed long enough to be latched
            // do not forcibly clear; controller clears when served; testbench will clear later
        end

endmodule
