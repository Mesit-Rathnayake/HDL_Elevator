module elevator_fsm(
    input  wire       clk,
    input  wire       reset,
    input  wire [3:0] floor_req,
    input  wire [3:0] call_up,
    input  wire [3:0] call_down,
    output reg  [1:0] current_floor,
    output reg        door_cmd,
    output reg        move_up,
    output reg        move_down
);

    reg [3:0] requests;

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            current_floor <= 0;
            requests      <= 0;
            door_cmd      <= 0;
            move_up       <= 0;
            move_down     <= 0;
        end else begin
            requests <= floor_req | call_up | call_down;

            // If a request is at current floor → open door
            if (requests[current_floor]) begin
                door_cmd <= 1;
                requests[current_floor] <= 0;
                move_up   <= 0;
                move_down <= 0;
            end

            // If door is open → close after 2 cycles
            else if (door_cmd == 1) begin
                door_cmd <= 0;
            end

            // Movement logic
            else begin
                if (requests > (1 << current_floor)) begin
                    move_up   <= 1;
                    move_down <= 0;
                end
                else if (requests < (1 << current_floor)) begin
                    move_up   <= 0;
                    move_down <= 1;
                end
                else begin
                    move_up   <= 0;
                    move_down <= 0;
                end
            end
        end
    end

endmodule
