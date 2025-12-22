module elevator_controller(
    input  wire        clk,
    input  wire        reset,
    input  wire [3:0]  floor_req,   // Inside elevator buttons
    input  wire [3:0]  call_up,     // Floor up buttons
    input  wire [3:0]  call_down,   // Floor down buttons
    output wire [1:0]  current_floor,
    output wire        door_open,
    output wire        motor_up,
    output wire        motor_down
);

    wire [3:0] pending_requests;
    wire       move_up_cmd, move_down_cmd; // from FSM
    wire       door_cmd;
    wire       move_up_eff, move_down_eff; // gated by door status

    // FSM handles request logic + movement decisions
    elevator_fsm fsm_unit(
        .clk(clk),
        .reset(reset),
        .floor_req(floor_req),
        .call_up(call_up),
        .call_down(call_down),
        .current_floor(current_floor),
        .door_cmd(door_cmd),
        .move_up(move_up_cmd),
        .move_down(move_down_cmd)
    );

    // Prevent movement while doors are open: start only after doors close
    assign move_up_eff   = move_up_cmd   & ~door_open;
    assign move_down_eff = move_down_cmd & ~door_open;

    // Motor controller
    motor_control motor_unit(
        .clk(clk),
        .reset(reset),
        .move_up(move_up_eff),
        .move_down(move_down_eff),
        .motor_up(motor_up),
        .motor_down(motor_down),
        .current_floor(current_floor)
    );

    // Door controller
    door_control door_unit(
        .clk(clk),
        .reset(reset),
        .door_cmd(door_cmd),
        .door_open(door_open)
    );

endmodule
