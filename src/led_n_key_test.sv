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
    inout  wire  tm_dio
);

    logic [7:0][7:0] digits;
    logic            ready;
    logic            busy;
    logic [15:0]     keys;

    logic [15:0]     keys_shown;
    logic            first_update;

    logic dio_in, dio_out, tm_rw;

    IOBUF tm_dio_io (
        .IO  (tm_dio),
        .O   (dio_in),
        .I   (dio_out),
        .OEN (~tm_rw)   // Active-LOW output enable
    );

    tm1638_16_b_led_n_key u_ctrl (
        .clk     (clk),
        .rst     (rst),
        .digits  (digits),
        .ready   (ready),
        .busy    (busy),
        .keys    (keys),
        .tm_cs   (tm_cs),
        .tm_clk  (tm_clk),
        .tm_rw  (tm_rw),
        .dio_in  (dio_in),
        .dio_out (dio_out)
    );

    // 4-bit hex to 7-segment {DP, G, F, E, D, C, B, A}
    function automatic logic [7:0] hex_to_7seg(input logic [3:0] val);
        unique case (val)
            4'h0: return 8'h3F;
            4'h1: return 8'h06;
            4'h2: return 8'h5B;
            4'h3: return 8'h4F;
            4'h4: return 8'h66;
            4'h5: return 8'h6D;
            4'h6: return 8'h7D;
            4'h7: return 8'h07;
            4'h8: return 8'h7F;
            4'h9: return 8'h6F;
            4'hA: return 8'h77;
            4'hB: return 8'h7C;
            4'hC: return 8'h39;
            4'hD: return 8'h5E;
            4'hE: return 8'h79;
            4'hF: return 8'h71;
        endcase
    endfunction

    always_ff @(posedge clk) begin
        if (rst) begin
            digits       <= '0;
            ready        <= 1'b0;
            keys_shown   <= 16'h0000;
            first_update <= 1'b1;
        end else begin
            ready <= 1'b0;

            // Update display on startup or whenever any button changes (only when not busy)
            if (!busy && (first_update || (keys != keys_shown))) begin
                digits[0]    <= 8'h00;
                digits[1]    <= 8'h00;
                digits[2]    <= 8'h00;
                digits[3]    <= 8'h00;
                digits[4]    <= hex_to_7seg(keys[15:12]);
                digits[5]    <= hex_to_7seg(keys[11:8]);
                digits[6]    <= hex_to_7seg(keys[7:4]);
                digits[7]    <= hex_to_7seg(keys[3:0]);

                keys_shown   <= keys;
                first_update <= 1'b0;
                ready        <= 1'b1;
            end
        end
    end

endmodule
