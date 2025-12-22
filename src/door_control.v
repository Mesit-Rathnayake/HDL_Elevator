module door_control(
    input  wire clk,
    input  wire reset,
    input  wire door_cmd,
    output reg  door_open
);

    reg [31:0] timer;

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            door_open <= 0;
            timer     <= 0;
        end
        else begin
            if (door_cmd) begin
                door_open <= 1;
                timer <= 20;     // door stays open for 20s
            end
            else if (timer > 0) begin
                timer <= timer - 1;
            end
            else begin
                door_open <= 0;
            end
        end
    end

endmodule
