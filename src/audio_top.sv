`timescale 1ns / 1ps
`default_nettype none

module audio_top (
    input  logic clk_in,      // Tang Primer 25K onboard oscillator (Pin E2)

    // Pmod I2S2 DAC outputs -> G5, G8, H7, J5
    output logic tx_mclk,
    output logic tx_lrck,
    output logic tx_sclk,
    output logic tx_sdout
);

    // -------------------------------------------------------------------------
    // 1. Divide input clock by 2 (works for both 50 MHz -> 25 MHz and 27 MHz -> 13.5 MHz)
    // -------------------------------------------------------------------------
    logic axis_clk = 1'b0;
    always_ff @(posedge clk_in) begin
        axis_clk <= ~axis_clk;
    end

    // -------------------------------------------------------------------------
    // 2. Simple Power-On Reset (releases after 255 clock cycles)
    // -------------------------------------------------------------------------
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

    // -------------------------------------------------------------------------
    // 3. Test Tone Generator (AXI4-Stream Master)
    // -------------------------------------------------------------------------
    logic [31:0] tx_axis_s_data;
    logic        tx_axis_s_valid;
    logic        tx_axis_s_ready;
    logic        tx_axis_s_last;

    logic [6:0]  tone_cnt  = 7'd0;
    logic        tone_sign = 1'b0;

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
                if (tone_cnt == 7'd49) begin
                    tone_cnt  <= 7'd0;
                    tone_sign <= ~tone_sign;
                end else begin
                    tone_cnt <= tone_cnt + 7'd1;
                end
            end
        end
    end

    // -------------------------------------------------------------------------
    // 4. Digilent axis_i2s2 Instantiation
    // -------------------------------------------------------------------------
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
