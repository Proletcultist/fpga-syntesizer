`timescale 1ns / 1ps
`default_nettype none

module axis_i2s2 (
    input  logic        axis_clk,
    input  logic        axis_resetn,

    input  logic [31:0] tx_axis_s_data,
    input  logic        tx_axis_s_valid,
    output logic        tx_axis_s_ready = 1'b0,
    input  logic        tx_axis_s_last,

    output logic [31:0] rx_axis_m_data,
    output logic        rx_axis_m_valid = 1'b0,
    input  logic        rx_axis_m_ready,
    output logic        rx_axis_m_last = 1'b0,

    output logic tx_mclk,
    output logic tx_lrck,
    output logic tx_sclk,
    output logic tx_sdout,
    output logic rx_mclk,
    output logic rx_lrck,
    output logic rx_sclk,
    input  logic rx_sdin
);
    logic [8:0] count = 9'd0;
    localparam EOF_COUNT = 9'd455;

    always_ff @(posedge axis_clk)
        count <= count + 1;

    logic lrck = count[8];
    logic sclk = count[2];
    logic mclk = axis_clk;
    
    assign tx_lrck = lrck;
    assign tx_sclk = sclk;
    assign tx_mclk = mclk;
    assign rx_lrck = lrck;
    assign rx_sclk = sclk;
    assign rx_mclk = mclk;

    /* AXIS SLAVE CONTROLLER */
    logic [31:0] tx_data_l = 0;
    logic [31:0] tx_data_r = 0;

    always_ff @(posedge axis_clk) begin
        if (!axis_resetn)
            tx_axis_s_ready <= 1'b0;
        else if (tx_axis_s_ready && tx_axis_s_valid && tx_axis_s_last)
            tx_axis_s_ready <= 1'b0;
        else if (count == 9'b0)
            tx_axis_s_ready <= 1'b0;
        else if (count == EOF_COUNT)
            tx_axis_s_ready <= 1'b1;
    end

    always_ff @(posedge axis_clk) begin
        if (!axis_resetn) begin
            tx_data_r <= 32'b0;
            tx_data_l <= 32'b0;
        end else if (tx_axis_s_valid && tx_axis_s_ready) begin
            if (tx_axis_s_last)
                tx_data_r <= tx_axis_s_data;
            else
                tx_data_l <= tx_axis_s_data;
        end
    end

    /* I2S TRANSMIT SHIFT REGISTERS */
    logic [23:0] tx_data_l_shift = 24'b0;
    logic [23:0] tx_data_r_shift = 24'b0;

    always_ff @(posedge axis_clk) begin
        if (count == 3'b000000111) begin
            tx_data_l_shift <= tx_data_l[23:0];
            tx_data_r_shift <= tx_data_r[23:0];
        end else if (count[2:0] == 3'b111 && count[7:3] >= 5'd1 && count[7:3] <= 5'd24) begin
            if (count[8])
                tx_data_r_shift <= {tx_data_r_shift[22:0], 1'b0};
            else
                tx_data_l_shift <= {tx_data_l_shift[22:0], 1'b0};
        end
    end

    always_comb begin
        if (count[7:3] <= 5'd24 && count[7:3] >= 4'd1) begin
            if (count[8])
                tx_sdout = tx_data_r_shift[23];
            else
                tx_sdout = tx_data_l_shift[23];
        end else begin
            tx_sdout = 1'b0;
        end
    end

    /* SYNCHRONIZE DATA IN TO AXIS CLOCK DOMAIN */
    logic [2:0] din_sync_shift = 3'd0;
    logic din_sync = din_sync_shift[2];
    
    always_ff @(posedge axis_clk)
        din_sync_shift <= {din_sync_shift[1:0], rx_sdin};

    /* I2S RECEIVE SHIFT REGISTERS */
    logic [23:0] rx_data_l_shift = 24'b0;
    logic [23:0] rx_data_r_shift = 24'b0;
    
    always_ff @(posedge axis_clk) begin
        if (count[2:0] == 3'b011 && count[7:3] <= 5'd24 && count[7:3] >= 5'd1) begin
            if (lrck)
                rx_data_r_shift <= {rx_data_r_shift, din_sync};
            else
                rx_data_l_shift <= {rx_data_l_shift, din_sync};
        end
    end

    /* AXIS MASTER CONTROLLER */
    logic [31:0] rx_data_l = 32'b0;
    logic [31:0] rx_data_r = 32'b0;
    
    always_ff @(posedge axis_clk) begin
        if (!axis_resetn) begin
            rx_data_l <= 32'b0;
            rx_data_r <= 32'b0;
        end else if (count == EOF_COUNT && !rx_axis_m_valid) begin
            rx_data_l <= {8'b0, rx_data_l_shift};
            rx_data_r <= {8'b0, rx_data_r_shift};
        end
    end

    assign rx_axis_m_data = (rx_axis_m_last) ? rx_data_r : rx_data_l;

    always_ff @(posedge axis_clk) begin
        if (!axis_resetn)    
            rx_axis_m_valid <= 1'b0;
        else if (count == EOF_COUNT && !rx_axis_m_valid)
            rx_axis_m_valid <= 1'b1;
        else if (rx_axis_m_valid && rx_axis_m_ready && rx_axis_m_last)
            rx_axis_m_valid <= 1'b0;
    end

    always_ff @(posedge axis_clk) begin
        if (!axis_resetn)
            rx_axis_m_last <= 1'b0;
        else if (count == EOF_COUNT && !rx_axis_m_valid)
            rx_axis_m_last <= 1'b0;
        else if (rx_axis_m_valid && rx_axis_m_ready)
            rx_axis_m_last <= ~rx_axis_m_last;
    end

endmodule