`timescale 1ns / 1ps
`default_nettype none

module audio_top (
    input  logic clk,    
    input  logic rst,     
    output logic led,     
    
    // Выходы на PMOD-AUDIO
    output logic pmod_mclk,
    output logic pmod_lrck,
    output logic pmod_sclk,
    output logic pmod_sdout
);

    logic axis_resetn;
    assign axis_resetn = ~rst;

    assign led = axis_resetn;

    logic        tx_valid;
    logic [31:0] tx_data;
    logic        tx_last;
    logic        tx_ready;

    tone_generator u_tone_gen (
        .axis_clk(clk),
        .axis_resetn(axis_resetn),
        .tx_axis_s_valid(tx_valid),
        .tx_axis_s_data(tx_data),
        .tx_axis_s_last(tx_last),
        .tx_axis_s_ready(tx_ready)
    );

    axis_i2s2 u_i2s_tx (
        .axis_clk(clk),
        .axis_resetn(axis_resetn),
        .tx_axis_s_data(tx_data),
        .tx_axis_s_valid(tx_valid),
        .tx_axis_s_ready(tx_ready),
        .tx_axis_s_last(tx_last),
        .tx_mclk(pmod_mclk),
        .tx_lrck(pmod_lrck),
        .tx_sclk(pmod_sclk),
        .tx_sdout(pmod_sdout),
        // Заглушки для неиспользуемых RX портов
        .rx_axis_m_data(),
        .rx_axis_m_valid(),
        .rx_axis_m_ready(1'b0),
        .rx_axis_m_last(),
        .rx_mclk(),
        .rx_lrck(),
        .rx_sclk(),
        .rx_sdin(1'b0)
    );

endmodule