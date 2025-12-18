# Elevator Controller - Block-Level Design Documentation

## System Overview

**Project:** 4-Floor Elevator Controller  
**Design Type:** Modular Hierarchical Verilog  
**Total Modules:** 4 (1 Top + 3 Sub-modules)

---

## System Architecture

The elevator controller implements a **hierarchical modular design** with clear separation of concerns:

```
┌─────────────────────────────────────────────────┐
│         ELEVATOR_CONTROLLER (Top Module)        │
│                                                 │
│  ┌──────────────┐  ┌──────────────┐  ┌────────┐│
│  │ elevator_fsm │  │motor_control │  │  door  ││
│  │   (Brain)    │  │  (Movement)  │  │control ││
│  └──────────────┘  └──────────────┘  └────────┘│
└─────────────────────────────────────────────────┘
```

---

## 1. TOP MODULE: elevator_controller

### Purpose
System integration module - connects all sub-modules and manages inter-module communication.

### Input/Output Specification

#### Inputs (6 signals)

| Signal | Width | Type | Description |
|--------|-------|------|-------------|
| `clk` | 1-bit | wire | System clock for synchronous operation |
| `reset` | 1-bit | wire | Asynchronous active-high reset |
| `floor_req[3:0]` | 4-bit | wire | Button panel inside elevator (one bit per floor 0-3) |
| `call_up[3:0]` | 4-bit | wire | Up call buttons located at each floor |
| `call_down[3:0]` | 4-bit | wire | Down call buttons located at each floor |

#### Outputs (4 signals)

| Signal | Width | Type | Description |
|--------|-------|------|-------------|
| `current_floor[1:0]` | 2-bit | wire | Current elevator position (0-3) |
| `door_open` | 1-bit | wire | Door status: 1=open, 0=closed |
| `motor_up` | 1-bit | wire | Motor moving upward indicator |
| `motor_down` | 1-bit | wire | Motor moving downward indicator |

### Overall Functionality
- **Integration:** Instantiates and connects FSM, motor control, and door control modules
- **Signal Routing:** Routes user inputs to FSM and system outputs to external world
- **No Logic:** Contains only structural connections (module instantiations)
- **Abstraction:** Provides clean interface hiding internal complexity

### I/O Selection Rationale
- **Multiple Request Inputs:** Separates inside elevator buttons from floor call buttons for different request priorities
- **2-bit Floor Encoding:** Supports 4 floors (2² = 4), easily scalable to 8 floors with 3 bits
- **Status Outputs:** Provides motor and door status for external monitoring/display systems

---

## 2. MODULE: elevator_fsm (Finite State Machine)

### Purpose
The "brain" of the elevator - handles all decision-making, request management, and control logic.

### Input/Output Specification

#### Inputs (5 signals)

| Signal | Width | Description |
|--------|-------|-------------|
| `clk` | 1-bit | System clock |
| `reset` | 1-bit | Asynchronous reset |
| `floor_req[3:0]` | 4-bit | Inside elevator button requests |
| `call_up[3:0]` | 4-bit | Floor up call requests |
| `call_down[3:0]` | 4-bit | Floor down call requests |

#### Outputs (4 signals)

| Signal | Width | Type | Description |
|--------|-------|------|-------------|
| `current_floor[1:0]` | 2-bit | reg | Current floor position |
| `door_cmd` | 1-bit | reg | Command to open door |
| `move_up` | 1-bit | reg | Command to move up |
| `move_down` | 1-bit | reg | Command to move down |

### Overall Functionality

1. **Request Queue Management**
   - Combines all request inputs (floor_req, call_up, call_down) into unified request register
   - Uses bitwise OR to maintain pending requests
   - Each bit represents a floor (bit 0 = floor 0, bit 3 = floor 3)

2. **Decision Logic**
   - Compares pending requests with current floor position
   - Determines movement direction using bit comparison
   - Issues movement commands (move_up/move_down) to motor control

3. **Door Control**
   - Detects when elevator reaches a requested floor
   - Issues `door_cmd` signal to open doors
   - Clears serviced request from queue

4. **Priority Logic**
   - Services requests based on binary comparison
   - Moves to higher floors when requests > current position
   - Moves to lower floors when requests < current position

### I/O Selection Rationale
- **Separate Request Inputs:** Allows for future priority implementation (e.g., emergency calls)
- **Command Outputs:** Outputs are commands, not direct control - enables motor module to add timing
- **Bidirectional current_floor:** FSM both reads and updates position for decision-making
- **Single-bit Commands:** Simple interface reduces complexity and improves modularity

---

## 3. MODULE: motor_control (Movement Control)

### Purpose
Physical motor control simulation with realistic timing and position tracking.

### Input/Output Specification

#### Inputs (4 signals)

| Signal | Width | Description |
|--------|-------|-------------|
| `clk` | 1-bit | System clock |
| `reset` | 1-bit | Asynchronous reset |
| `move_up` | 1-bit | Command from FSM to move up |
| `move_down` | 1-bit | Command from FSM to move down |

#### Outputs (3 signals)

| Signal | Width | Type | Description |
|--------|-------|------|-------------|
| `motor_up` | 1-bit | reg | Actual motor driver signal (upward) |
| `motor_down` | 1-bit | reg | Actual motor driver signal (downward) |
| `current_floor[1:0]` | 2-bit | reg | Real-time floor position |

### Overall Functionality

1. **Movement Timing**
   - Implements 32-bit counter for realistic floor transition delay
   - Requires 50 clock cycles to complete one floor movement
   - Simulates physical motor acceleration and travel time

2. **Position Tracking**
   - Increments/decrements `current_floor` after counter reaches 50
   - Provides real-time position feedback to FSM
   - Resets counter after each floor transition

3. **Boundary Protection**
   - Prevents movement beyond floor 3 (maximum)
   - Prevents movement below floor 0 (ground floor)
   - Hardware safety feature independent of FSM logic

4. **Motor Driver Signals**
   - Generates `motor_up` and `motor_down` for external motor hardware
   - Ensures only one direction active at a time
   - Stops motor when no movement commanded

### I/O Selection Rationale
- **Separate Command/Execution:** `move_up` (command) vs `motor_up` (actual driver) allows timing insertion
- **Counter Implementation:** Creates realistic delay without complex FSM states
- **Position Output:** Feedback to FSM enables closed-loop control
- **Boundary Logic:** Hardware-level safety independent of software commands

---

## 4. MODULE: door_control (Door Timing)

### Purpose
Door operation timing and automatic closure management.

### Input/Output Specification

#### Inputs (3 signals)

| Signal | Width | Description |
|--------|-------|-------------|
| `clk` | 1-bit | System clock |
| `reset` | 1-bit | Asynchronous reset |
| `door_cmd` | 1-bit | Command from FSM to open door |

#### Outputs (1 signal)

| Signal | Width | Type | Description |
|--------|-------|------|-------------|
| `door_open` | 1-bit | reg | Door status: 1=open, 0=closed |

### Overall Functionality

1. **Door Opening**
   - Responds to `door_cmd` from FSM
   - Immediately sets `door_open` to 1
   - Initializes timer to 20 clock cycles

2. **Auto-Timer**
   - Counts down from 20 on each clock cycle
   - Keeps door open for fixed duration
   - Simulates passenger boarding time

3. **Automatic Closure**
   - Closes door when timer reaches 0
   - Sets `door_open` to 0
   - No external intervention required

4. **Safety Logic**
   - Ensures door remains open for minimum safe time
   - Prevents premature closure during passenger entry/exit
   - Simple, reliable timing mechanism

### I/O Selection Rationale
- **Single Command Input:** Simple interface - FSM just triggers opening
- **Status Output:** Provides feedback for display systems and safety interlocks
- **Internal Timer:** Eliminates need for FSM to manage door timing
- **Auto-Close:** Prevents doors remaining open indefinitely

---

## Inter-Module Communication

### Data Flow Diagram

```
User Inputs (floor_req, call_up, call_down)
          ↓
    ┌─────────────┐
    │ ELEVATOR_FSM│ ← current_floor (feedback)
    │  (Decision) │
    └─────────────┘
          ↓  ↓
   door_cmd  move_up/move_down
          ↓        ↓
    ┌──────────┐  ┌─────────────┐
    │   DOOR   │  │MOTOR_CONTROL│
    │ CONTROL  │  │ (Execution) │
    └──────────┘  └─────────────┘
          ↓              ↓
     door_open    motor_up/motor_down
                   current_floor (output)
```

### Communication Sequence

1. **Request Phase**
   - User presses buttons (floor_req, call_up, call_down)
   - Signals routed through top module to FSM
   - FSM registers requests in internal queue

2. **Decision Phase**
   - FSM reads current position from motor_control
   - Compares pending requests with current floor
   - Issues move_up or move_down command

3. **Execution Phase**
   - Motor control receives movement command
   - Starts counter and activates motor driver signals
   - Updates current_floor after 50 clock cycles

4. **Service Phase**
   - FSM detects arrival at requested floor
   - Issues door_cmd to door_control
   - Clears serviced request from queue

5. **Feedback Loop**
   - current_floor continuously fed back to FSM
   - FSM makes next decision based on updated position
   - Cycle repeats until all requests serviced

---

## Design Rationale

### Why Modular Design?

1. **Separation of Concerns**
   - FSM handles logic, motor handles timing, door handles duration
   - Each module has single, well-defined responsibility
   - Reduces complexity and cognitive load

2. **Testability**
   - Can test FSM logic independently with mock motor
   - Can verify motor timing without FSM complexity
   - Can validate door timing in isolation

3. **Reusability**
   - Motor control module reusable in other motion systems
   - Door control applicable to automatic doors elsewhere
   - FSM logic adaptable to different elevator configurations

4. **Maintainability**
   - Changes to door timing don't affect FSM logic
   - Motor speed adjustments isolated to one module
   - Bug fixes localized to specific module

5. **Synthesis Optimization**
   - Tools optimize each module separately
   - Better resource utilization
   - Improved timing closure

### I/O Selection Principles

1. **Minimal Interface**
   - Only necessary signals cross module boundaries
   - Reduces coupling between modules
   - Simplifies integration and debugging

2. **Standard Bit Widths**
   - 2-bit floor encoding (scalable to 3-bit for 8 floors)
   - 4-bit request vectors (one bit per floor)
   - Standard widths simplify synthesis

3. **Synchronous Design**
   - All modules share same clock
   - Simplifies timing analysis
   - Eliminates clock domain crossing issues

4. **Clear Signal Direction**
   - No bidirectional (inout) signals
   - Unambiguous data flow
   - Easier to understand and verify

5. **Command/Status Separation**
   - Commands flow from FSM to actuators
   - Status flows from actuators to FSM
   - Prevents circular dependencies

### Scalability Considerations

- **Adding Floors:** Increase floor_req width and current_floor width
- **Adding Features:** Insert new modules without modifying existing ones
- **Priority System:** Extend FSM with priority logic, no changes to motor/door
- **Multiple Elevators:** Replicate system, add scheduling module above

---

## Verification Strategy

### Testbench Coverage

The testbench ([tb/elevator_tb.v](tb/elevator_tb.v)) validates:

1. **Single Floor Requests** - Basic up/down movement
2. **Multi-Floor Up Requests** - Services multiple upward floors
3. **Multi-Floor Down Requests** - Services multiple downward floors
4. **Mixed Direction Requests** - Handles both directions
5. **In-Flight Requests** - Accepts new requests while moving
6. **Idle Return** - Returns to idle after servicing all requests

### Key Verification Points

- **Reset Functionality:** All modules initialize correctly
- **Request Handling:** All request types properly registered
- **Movement Timing:** 50 clock cycles per floor transition
- **Door Timing:** 20 clock cycle door open duration
- **Boundary Conditions:** No movement beyond floors 0-3
- **Request Clearing:** Serviced floors removed from queue

---

## Synthesis Considerations

1. **Avoided SystemVerilog Features**
   - Used Verilog parameters instead of enum
   - Standard reg/wire declarations
   - Compatible with all synthesis tools

2. **Proper Register Declarations**
   - Used `reg [31:0]` instead of `integer` for counters
   - Ensures predictable synthesis
   - Clear bit-width for resource estimation

3. **Synchronous Design**
   - All state changes on clock edge
   - Asynchronous reset only
   - Meets synthesis best practices

4. **No Combinational Loops**
   - Clear separation of combinational and sequential logic
   - Prevents timing violations
   - Ensures reliable operation

---

## Summary

This elevator controller demonstrates professional digital design principles:

- ✅ **Modular Architecture** - Clear module boundaries and responsibilities
- ✅ **Well-Defined Interfaces** - Minimal, purposeful I/O signals
- ✅ **Realistic Timing** - Simulates actual elevator behavior
- ✅ **Safety Features** - Boundary protection and auto-door closure
- ✅ **Scalable Design** - Easy to extend for more floors or features
- ✅ **Synthesis-Ready** - Standard Verilog, proper declarations
- ✅ **Fully Verified** - Comprehensive testbench coverage

---

**Document Version:** 1.0  
**Date:** December 17, 2025  
**Design Files Location:** d:\Education\HDL\elevator_project\src\
