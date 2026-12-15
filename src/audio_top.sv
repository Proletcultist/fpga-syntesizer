`timescale 1ns / 1ps
`default_nettype none

module audio_top (
    input  logic clk_in,  

    output logic tx_mclk,
    output logic tx_lrck,
    output logic tx_sclk,
    output logic tx_sdout
);


    logic axis_clk = 1'b0;
    always_ff @(posedge clk_in) begin
        axis_clk <= ~axis_clk;
    end


    logic [7:0] por_cnt   = 8'd0;
    logic       sys_rst_n = 1'b0;

    always_ff @(posedge axis_clk) begin
        if (por_cnt != 8'hFF) begin
            por_cnt   <= por_cnt + 8'd1;
            sys_rst_n <= 1'b0;
        end else begin
            sys_rst_n <= 1'b1;
        end
    end

    logic [31:0] tx_axis_s_data;
    logic        tx_axis_s_valid;
    logic        tx_axis_s_ready;
    logic        tx_axis_s_last;

    logic [6:0]  tone_cnt  = 7'd0;
    logic        tone_sign = 1'b0;

    localparam logic [6:0] NOTE_C = 7'd92; //до
    localparam logic [6:0] NOTE_D = 7'd82; //ре
    localparam logic [6:0] NOTE_E = 7'd73; //ми
    localparam logic [6:0] NOTE_F = 7'd69; //фа
    localparam logic [6:0] NOTE_G = 7'd61; //соль
    localparam logic [6:0] NOTE_A = 7'd55; //ля
    localparam logic [6:0] NOTE_B = 7'd49; //си
    
    logic [24:0] time_cnt = 25'd0;
    logic [2:0] note_sel = 3'd0; 
    logic        direction = 1'b1;

    always_ff @(posedge axis_clk) begin
        if (!sys_rst_n) begin
            time_cnt  <= 25'd0;
            note_sel  <= 3'd0;
            direction <= 1'b1;
        end else begin
            if (time_cnt == 25'd99_999_999) begin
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
    end

    logic [6:0] tone_threshold;
    always_comb begin
        case (note_sel)
            3'd0: tone_threshold = NOTE_C;
            3'd1: tone_threshold = NOTE_D;
            3'd2: tone_threshold = NOTE_E;
            3'd3: tone_threshold = NOTE_F;
            3'd4: tone_threshold = NOTE_G;
            3'd5: tone_threshold = NOTE_A;
            3'd6: tone_threshold = NOTE_B;
            default: tone_threshold = NOTE_C;
        endcase
    end

    localparam logic [23:0] AMP_POS = 24'h100000;
    localparam logic [23:0] AMP_NEG = 24'hF00000;

    assign tx_axis_s_valid = 1'b1;
    assign tx_axis_s_data  = {8'h00, (tone_sign ? AMP_POS : AMP_NEG)};

    always_ff @(posedge axis_clk) begin
        if (!sys_rst_n) begin
            tx_axis_s_last <= 1'b0;
            tone_cnt       <= 7'd0;
            tone_sign      <= 1'b0;
        end else if (tx_axis_s_valid && tx_axis_s_ready) begin
            tx_axis_s_last <= ~tx_axis_s_last;

            if (tx_axis_s_last) begin
                if (tone_cnt == tone_threshold) begin
                    tone_cnt  <= 7'd0;
                    tone_sign <= ~tone_sign;
                end else begin
                    tone_cnt <= tone_cnt + 7'd1;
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
