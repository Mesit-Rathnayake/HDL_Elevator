module motor_control(
    input  wire clk,
    input  wire reset,
    input  wire move_up,
    input  wire move_down,
    output reg  motor_up,
    output reg  motor_down,
    output reg [1:0] current_floor
);

    reg [31:0] counter;

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            motor_up      <= 0;
            motor_down    <= 0;
            current_floor <= 0;
            counter       <= 0;
        end else begin
            if (move_up) begin
                motor_up   <= 1;
                motor_down <= 0;
                counter <= counter + 1;
                if (counter == 50) begin
                    if (current_floor < 3)
                        current_floor <= current_floor + 1;
                    counter <= 0;
                end
            end
            else if (move_down) begin
                motor_up   <= 0;
                motor_down <= 1;
                counter <= counter + 1;
                if (counter == 50) begin
                    if (current_floor > 0)
                        current_floor <= current_floor - 1;
                    counter <= 0;
                end
            end
            else begin
                motor_up   <= 0;
                motor_down <= 0;
                counter    <= 0;
            end
        end
    end

endmodule
