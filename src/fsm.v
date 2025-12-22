module elevator_fsm(
    input  wire       clk,
    input  wire       reset,
    input  wire [3:0] floor_req,
    input  wire [3:0] call_up,
    input  wire [3:0] call_down,
    input  wire [1:0] current_floor,
    output reg        door_cmd,
    output reg        move_up,
    output reg        move_down
);

    // Latch pending requests; clear when served at a floor.
    reg [3:0] pending;
    // Track last seen inputs to capture rising edges only
    reg [3:0] last_inputs;

    wire [3:0] inputs_now = floor_req | call_up | call_down;
    wire [3:0] new_inputs  = inputs_now & ~last_inputs; // rising edges only

    // Helper wires to check any requests above/below current floor
    wire any_above = (current_floor == 2'd0) ? |pending[3:1] :
                     (current_floor == 2'd1) ? |pending[3:2] :
                     (current_floor == 2'd2) ? |pending[3:3] : 1'b0;
    wire any_below = (current_floor == 2'd3) ? |pending[2:0] :
                     (current_floor == 2'd2) ? |pending[1:0] :
                     (current_floor == 2'd1) ? |pending[0:0] : 1'b0;

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            pending       <= 4'b0000;
            last_inputs   <= 4'b0000;
            door_cmd      <= 1'b0;
            move_up       <= 1'b0;
            move_down     <= 1'b0;
        end else begin
            // Capture new button presses once
            last_inputs <= inputs_now;
            pending     <= pending | new_inputs;

            // Serve request at current floor
            if (pending[current_floor]) begin
                door_cmd <= 1'b1;        // pulse open command
                // clear this floor's pending request
                pending[current_floor] <= 1'b0;
                // stop while doors are commanded
                move_up   <= 1'b0;
                move_down <= 1'b0;
            end
            // De-assert door command in next cycle
            else if (door_cmd) begin
                door_cmd <= 1'b0;
            end
            // Decide movement based on remaining pending requests
            else begin
                if (any_above) begin
                    move_up   <= 1'b1;
                    move_down <= 1'b0;
                end else if (any_below) begin
                    move_up   <= 1'b0;
                    move_down <= 1'b1;
                end else begin
                    move_up   <= 1'b0;
                    move_down <= 1'b0;
                end
            end
        end
    end

endmodule
