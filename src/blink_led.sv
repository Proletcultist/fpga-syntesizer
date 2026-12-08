// Blink LED — Tang Primer 25K
// Divides the 27 MHz onboard clock down to 1 Hz and toggles an LED.
// "Hello World" of FPGA development.

module blink_led #(
    parameter int CLOCK_FREQ = 27_000_000,  // 27 MHz
    parameter int BLINK_FREQ = 1,           // 1 Hz
    localparam int COUNTER_MAX = CLOCK_FREQ / (2 * BLINK_FREQ) - 1
)(
    input  logic clk,  // 27 MHz onboard clock
    input  logic rst,  // Active-high reset (button S1, H10, PULL_MODE=DOWN)
    output logic led   // LED output
);

    logic [24:0] counter;

    always_ff @(posedge clk) begin
        if (rst) begin
            counter <= '0;
            led     <= '0;
        end else begin
            if (counter >= COUNTER_MAX[24:0]) begin
                counter <= '0;
                led     <= ~led;
            end else begin
                counter <= counter + 1'b1;
            end
        end
    end

endmodule
