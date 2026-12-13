(* blackbox *)
module IOBUF (
    output O,
    inout  IO,
    input  I,
    input  OEN
);
endmodule

module led_n_key_test (
    input  logic clk,
    input  logic rst,

    output logic tm_cs,
    output logic tm_clk,
    inout  logic  tm_dio
);

    localparam logic HIGH = 1'b1;
    localparam logic LOW  = 1'b0;

    localparam logic [6:0]
        S_1   = 7'b0000110,
        S_2   = 7'b1011011,
        S_3   = 7'b1001111,
        S_4   = 7'b1100110,
        S_5   = 7'b1101101,
        S_6   = 7'b1111101,
        S_7   = 7'b0000111,
        S_8   = 7'b1111111,
        S_BLK = 7'b0000000;

    localparam logic [7:0]
        C_READ  = 8'b01000010,
        C_WRITE = 8'b01000000,
        C_DISP  = 8'b10001111,
        C_ADDR  = 8'b11000000;

    // 27 MHz / 2^20 ~= 25.7 Hz scanner step rate
    localparam int CLK_DIV = 19;

    logic [5:0]       instruction_step;
    logic [7:0]       keys;
    logic [7:0]       larson;
    logic             larson_dir;
    logic [CLK_DIV:0] counter;

    logic tm_rw;
    logic dio_in;
    logic dio_out;

    IOBUF tm_dio_io (
        .IO  (tm_dio),
        .O   (dio_in),
        .I   (dio_out),
        .OEN (~tm_rw)
    );

    logic       tm_latch;
    logic       busy;
    logic [7:0] tm_in;
    logic [7:0] tm_out;

    tm1638 u_tm1638 (
        .clk        (clk),
        .rst        (rst),
        .data_latch (tm_latch),
        .data_in    (tm_out),
        .data_out   (tm_in),
        .rw         (tm_rw),
        .busy       (busy),
        .sclk       (tm_clk),
        .dio_in     (dio_in),
        .dio_out    (dio_out)
    );

    // Display digit 1-8 and light decimal point if corresponding key is pressed
    task automatic display_digit(input logic [2:0] key, input logic [6:0] segs);
        tm_latch <= HIGH;
        if (keys[key])
            tm_out <= {1'b1, S_BLK}; // Decimal point ON
        else
            tm_out <= {1'b0, segs};  // Digit segments ON, decimal OFF
    endtask

    // Animate discrete LEDs 1-8
    task automatic display_led(input logic [2:0] dot);
        tm_latch <= HIGH;
        tm_out   <= {7'b0, larson[dot]};
    endtask

    always_ff @(posedge clk) begin
        if (rst) begin
            instruction_step <= 6'b0;
            tm_cs            <= HIGH;
            tm_rw            <= HIGH;
            tm_latch         <= LOW;

            counter          <= '0;
            keys             <= 8'b0;
            larson_dir       <= 1'b0;
            larson           <= 8'b00010000;
        end else begin
            if (&counter) begin
                larson_dir <= larson[6] ? 1'b0 : (larson[1] ? 1'b1 : larson_dir);

                if (larson_dir)
                    larson <= {larson[6:0], larson[7]};
                else
                    larson <= {larson[0], larson[7:1]};
            end

            if (counter[0] && ~busy) begin
                unique0 case (instruction_step)
                    // *** READ KEYS ***
                    6'd1:  {tm_cs, tm_rw}     <= {LOW, HIGH};
                    6'd2:  {tm_latch, tm_out} <= {HIGH, C_READ}; // Send read-keys cmd
                    6'd3:  {tm_latch, tm_rw}  <= {HIGH, LOW};    // Read byte 1

                    6'd4:  {keys[7], keys[3]} <= {tm_in[0], tm_in[4]};
                    6'd5:  tm_latch           <= HIGH;           // Read byte 2
                    6'd6:  {keys[6], keys[2]} <= {tm_in[0], tm_in[4]};
                    6'd7:  tm_latch           <= HIGH;           // Read byte 3
                    6'd8:  {keys[5], keys[1]} <= {tm_in[0], tm_in[4]};
                    6'd9:  tm_latch           <= HIGH;           // Read byte 4
                    6'd10: {keys[4], keys[0]} <= {tm_in[0], tm_in[4]};
                    6'd11: tm_cs              <= HIGH;

                    // *** SET WRITE MODE ***
                    6'd12: {tm_cs, tm_rw}     <= {LOW, HIGH};
                    6'd13: {tm_latch, tm_out} <= {HIGH, C_WRITE};
                    6'd14: tm_cs              <= HIGH;

                    // *** WRITE DISPLAY & LEDS ***
                    6'd15: {tm_cs, tm_rw}     <= {LOW, HIGH};
                    6'd16: {tm_latch, tm_out} <= {HIGH, C_ADDR};

                    6'd17: display_digit(3'd7, S_1); // Digit 1
                    6'd18: display_led(3'd0);        // LED 1
                    6'd19: display_digit(3'd6, S_2); // Digit 2
                    6'd20: display_led(3'd1);        // LED 2
                    6'd21: display_digit(3'd5, S_3); // Digit 3
                    6'd22: display_led(3'd2);        // LED 3
                    6'd23: display_digit(3'd4, S_4); // Digit 4
                    6'd24: display_led(3'd3);        // LED 4
                    6'd25: display_digit(3'd3, S_5); // Digit 5
                    6'd26: display_led(3'd4);        // LED 5
                    6'd27: display_digit(3'd2, S_6); // Digit 6
                    6'd28: display_led(3'd5);        // LED 6
                    6'd29: display_digit(3'd1, S_7); // Digit 7
                    6'd30: display_led(3'd6);        // LED 7
                    6'd31: display_digit(3'd0, S_8); // Digit 8
                    6'd32: display_led(3'd7);        // LED 8

                    6'd33: tm_cs              <= HIGH;

                    // *** ENABLE DISPLAY ***
                    6'd34: {tm_cs, tm_rw}     <= {LOW, HIGH};
                    6'd35: {tm_latch, tm_out} <= {HIGH, C_DISP};
                    6'd36: {tm_cs, instruction_step} <= {HIGH, 6'b0};
                endcase

                instruction_step <= instruction_step + 6'd1;

            end else if (busy) begin
                tm_latch <= LOW;
            end

            counter <= counter + 1'b1;
        end
    end

endmodule
