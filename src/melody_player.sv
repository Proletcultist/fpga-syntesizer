`timescale 1ns / 1ps
`default_nettype none

module melody_player (
    input  logic clk_in,
    input  logic en,            // 1 = play note, 0 = digital silence
    input  logic  [2:0] note,   // 0=C(до), 1=D(ре), 2=E(ми), 3=F(фа), 4=G(соль), 5=A(ля), 6=B(си)
    input  logic  [2:0] octave, // Текущая октава C4 - первая
    output logic tx_mclk,
    output logic tx_lrck,
    output logic tx_sclk,
    output logic tx_sdout
);

    logic axis_clk = 1'b0;
    always_ff @(posedge clk_in) axis_clk <= ~axis_clk;

    logic [7:0] por_cnt = 8'd0;
    logic sys_rst_n = 1'b0;
    always_ff @(posedge axis_clk) begin
        if (por_cnt != 8'hFF) begin
            por_cnt <= por_cnt + 8'd1;
            sys_rst_n <= 1'b0;
        end else begin
            sys_rst_n <= 1'b1;
        end
    end

    localparam logic [9:0] NOTE_C = 10'd92;
    localparam logic [9:0] NOTE_D = 10'd82;
    localparam logic [9:0] NOTE_E = 10'd73;
    localparam logic [9:0] NOTE_F = 10'd69;
    localparam logic [9:0] NOTE_G = 10'd61;
    localparam logic [9:0] NOTE_A = 10'd55;
    localparam logic [9:0] NOTE_B = 10'd49;

    logic [9:0] base_threshold;
    
    always_comb begin
        case (note)
            3'd0: base_threshold = NOTE_C;
            3'd1: base_threshold = NOTE_D;
            3'd2: base_threshold = NOTE_E;
            3'd3: base_threshold = NOTE_F;
            3'd4: base_threshold = NOTE_G;
            3'd5: base_threshold = NOTE_A;
            3'd6: base_threshold = NOTE_B;
            default: base_threshold = NOTE_C;
        endcase
    end

    //octave 3 - малая октава (C3,D3 и т.д)
    //octave 4 - первая октава
    //octave 5 - вторая октава (C5,D5 и т.д)
    //надеюсь, октавы 1,2 и 6 тоже будут работать. По идее должны.
    logic [9:0] tone_threshold;
    assign tone_threshold = (octave >= 3'd4) ? 
                            (base_threshold >> (octave - 3'd4)) : 
                            (base_threshold << (3'd4 - octave));
    

    logic [31:0] tx_axis_s_data;
    logic tx_axis_s_valid = 1'b1;
    logic tx_axis_s_ready;
    logic tx_axis_s_last;
    logic [9:0] tone_cnt = 10'd0;
    logic tone_sign = 1'b0;
    logic en_axis   = 1'b0;

    localparam logic [23:0] AMP_POS = 24'h100000;
    localparam logic [23:0] AMP_NEG = 24'hF00000;

    assign tx_axis_s_data = en_axis ? {8'h00, (tone_sign ? AMP_POS : AMP_NEG)} : 32'h0000_0000;

    always_ff @(posedge axis_clk) begin
        if (!sys_rst_n) begin
            tx_axis_s_last <= 1'b0;
            tone_cnt       <= 10'd0;
            tone_sign      <= 1'b0;
            en_axis        <= 1'b0;
        end else begin
            en_axis <= en;

            if (tx_axis_s_valid && tx_axis_s_ready) begin
                tx_axis_s_last <= ~tx_axis_s_last;
                if (tx_axis_s_last) begin
                    if (tone_cnt >= tone_threshold) begin
                        tone_cnt  <= 10'd0;
                        tone_sign <= ~tone_sign;
                    end else begin
                        tone_cnt <= tone_cnt + 10'd1;
                    end
                end
            end
        end
    end

    axis_i2s2 u_axis_i2s2 (
        .axis_clk        (axis_clk),
        .axis_resetn     (sys_rst_n),
        .tx_axis_s_data  (tx_axis_s_data),
        .tx_axis_s_valid (tx_axis_s_valid),
        .tx_axis_s_ready (tx_axis_s_ready),
        .tx_axis_s_last  (tx_axis_s_last),
        .rx_axis_m_data  (),
        .rx_axis_m_valid (),
        .rx_axis_m_ready (1'b0),
        .rx_axis_m_last  (),
        .tx_mclk         (tx_mclk),
        .tx_lrck         (tx_lrck),
        .tx_sclk         (tx_sclk),
        .tx_sdout        (tx_sdout),
        .rx_mclk         (),
        .rx_lrck         (),
        .rx_sclk         (),
        .rx_sdin         (1'b0)
    );

endmodule
`default_nettype wire
