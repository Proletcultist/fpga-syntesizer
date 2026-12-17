`timescale 1ns / 1ps
`default_nettype none

module audio_top (
    input  logic clk_in,
    output logic tx_mclk,
    output logic tx_lrck,
    output logic tx_sclk,
    output logic tx_sdout
);

    logic [24:0] time_cnt = 25'd0;
    logic [2:0] note_sel = 3'd0;
    logic direction = 1'b1;

    always_ff @(posedge clk_in) begin
        if (time_cnt == 25'd24_999_999) begin
            time_cnt <= 25'd0;
            if (note_sel == 3'd6) begin
                note_sel  <= 3'd5;
                direction <= 1'b0;
            end else if (note_sel == 3'd0) begin
                note_sel  <= 3'd1;
                direction <= 1'b1;
            end else begin
                note_sel <= direction ? (note_sel + 3'd1) : (note_sel - 3'd1);
            end
        end else begin
            time_cnt <= time_cnt + 25'd1;
        end
    end

    logic [2:0] octave;
    assign octave = direction ? 3'd4 : 3'd5;

    melody_player u_melody_player (
        .clk_in   (clk_in),
        .note     (note_sel),
        .octave   (octave),
        .tx_mclk  (tx_mclk),
        .tx_lrck  (tx_lrck),
        .tx_sclk  (tx_sclk),
        .tx_sdout (tx_sdout)
    );

endmodule
`default_nettype wire