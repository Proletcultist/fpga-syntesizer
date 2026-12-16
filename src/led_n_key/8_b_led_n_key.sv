module tm1638_8_b_led_n_key #(
    parameter int LARSON_CLK_DIV = 19  // 27 MHz / 2^20 ~= 25.7 Hz step rate
) (
    input  logic            clk,
    input  logic            rst,

    input  logic [7:0][7:0] digits,    // digits[0] leftmost
    input  logic            ready,     // Trigger transfer of "digits" on next loop iteration
    input  logic            larson_en, // 1 = animate Larson LEDs, 0 = LEDs off
    output logic            busy,      // 1 = currently writing "digits" to tm1638
    output logic [7:0]      keys,      // Continuously updated 8-button state

    output logic            tm_cs,
    output logic            tm_clk,
    input  logic            dio_in,
    output logic            dio_out,
    output logic            tm_rw
);

    localparam logic HIGH = 1'b1;
    localparam logic LOW  = 1'b0;

    localparam logic [7:0]
        C_READ  = 8'b01000010,
        C_WRITE = 8'b01000000,
        C_DISP  = 8'b10001111,
        C_ADDR  = 8'b11000000;

    logic [5:0]              instruction_step;
    logic [7:0]              keys_next;
    logic [7:0]              larson;
    logic                    larson_dir;
    logic [LARSON_CLK_DIV:0] counter;

    logic                    ready_pending;
    logic [7:0][7:0]         digits_buf;

    logic       tm_latch;
    logic       tm_busy;
    logic [7:0] tm_in;
    logic [7:0] tm_out;

    tm1638 u_tm1638 (
        .clk        (clk),
        .rst        (rst),
        .data_latch (tm_latch),
        .data_in    (tm_out),
        .data_out   (tm_in),
        .rw         (tm_rw),
        .busy       (tm_busy),
        .sclk       (tm_clk),
        .dio_in     (dio_in),
        .dio_out    (dio_out)
    );

    task automatic send_digit(input logic [2:0] idx);
        tm_latch <= HIGH;
        if (busy) begin
            tm_out          <= digits[idx];
            digits_buf[idx] <= digits[idx];
        end else begin
            tm_out          <= digits_buf[idx];
        end
    endtask

    task automatic send_led(input logic [2:0] idx);
        tm_latch <= HIGH;
        tm_out   <= {7'b0, (larson_en ? larson[idx] : 1'b0)};
    endtask

    always_ff @(posedge clk) begin
        if (rst) begin
            instruction_step <= 6'd1;
            tm_cs            <= HIGH;
            tm_rw            <= HIGH;
            tm_latch         <= LOW;
            tm_out           <= 8'b0;

            busy             <= LOW;
            ready_pending    <= LOW;
            digits_buf       <= '0;

            counter          <= '0;
            keys             <= 8'b0;
            keys_next        <= 8'b0;
            larson_dir       <= 1'b0;
            larson           <= 8'b00010000;
        end else begin
            if (ready && !busy) begin
                ready_pending <= HIGH;
            end

            if (&counter && larson_en) begin
                larson_dir <= larson[6] ? 1'b0 : (larson[1] ? 1'b1 : larson_dir);

                if (larson_dir)
                    larson <= {larson[6:0], larson[7]};
                else
                    larson <= {larson[0], larson[7:1]};
            end

            if (counter[0] && ~tm_busy) begin
                instruction_step <= instruction_step + 6'd1;

                unique0 case (instruction_step)
                    // Read keys
                    6'd1:  {tm_cs, tm_rw}     <= {LOW, HIGH};
                    6'd2:  {tm_latch, tm_out} <= {HIGH, C_READ};
                    6'd3:  {tm_latch, tm_rw}  <= {HIGH, LOW};

                    6'd4:  {keys_next[7], keys_next[3]} <= {tm_in[0], tm_in[4]};
                    6'd5:  tm_latch                     <= HIGH;
                    6'd6:  {keys_next[6], keys_next[2]} <= {tm_in[0], tm_in[4]};
                    6'd7:  tm_latch                     <= HIGH;
                    6'd8:  {keys_next[5], keys_next[1]} <= {tm_in[0], tm_in[4]};
                    6'd9:  tm_latch                     <= HIGH;
                    6'd10: {keys_next[4], keys_next[0]} <= {tm_in[0], tm_in[4]};
                    6'd11: begin
                        tm_cs <= HIGH;
                        keys  <= keys_next;

                        if (ready || ready_pending) begin
                            busy          <= HIGH;
                            ready_pending <= LOW;
                        end
                    end

                    // Set write mode
                    6'd12: {tm_cs, tm_rw}     <= {LOW, HIGH};
                    6'd13: {tm_latch, tm_out} <= {HIGH, C_WRITE};
                    6'd14: tm_cs              <= HIGH;

                    // Write all digits and leds
                    6'd15: {tm_cs, tm_rw}     <= {LOW, HIGH};
                    6'd16: {tm_latch, tm_out} <= {HIGH, C_ADDR};

                    6'd17: send_digit(3'd0);
                    6'd18: send_led(3'd0);
                    6'd19: send_digit(3'd1);
                    6'd20: send_led(3'd1);
                    6'd21: send_digit(3'd2);
                    6'd22: send_led(3'd2);
                    6'd23: send_digit(3'd3);
                    6'd24: send_led(3'd3);
                    6'd25: send_digit(3'd4);
                    6'd26: send_led(3'd4);
                    6'd27: send_digit(3'd5);
                    6'd28: send_led(3'd5);
                    6'd29: send_digit(3'd6);
                    6'd30: send_led(3'd6);
                    6'd31: send_digit(3'd7);
                    6'd32: send_led(3'd7);

                    6'd33: tm_cs              <= HIGH;

                    // Enable display and loop
                    6'd34: {tm_cs, tm_rw}     <= {LOW, HIGH};
                    6'd35: {tm_latch, tm_out} <= {HIGH, C_DISP};
                    6'd36: begin
                        tm_cs            <= HIGH;
                        busy             <= LOW;
                        instruction_step <= 6'd1;
                    end
                endcase

            end else if (tm_busy) begin
                tm_latch <= LOW;
            end

            counter <= counter + 1'b1;
        end
    end

endmodule
