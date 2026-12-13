// System verilog rework of https://github.com/alangarf/tm1638-verilog

module tm1638(
    input logic  clk,
    input logic  rst,

    input logic  data_latch,
    input logic  [7:0] data_in,     // byte to send to tm1638
    output logic  [7:0] data_out,   // byte received from tm1638
    input logic  rw,                // 0 - read, 1 - write

    output logic busy,

    output logic sclk,
    input logic  dio_in,
    output logic dio_out
    );

    localparam CLK_DIV = 5; // 27 MHz / 2^5 = 843.75 KHz
    localparam CLK_DIV1 = CLK_DIV - 1;

    typedef enum logic [1:0] {
        S_IDLE,
        S_WAIT,
        S_TRANSFER
    } state_t;

    state_t cur_state, next_state;
    logic [CLK_DIV1:0] sclk_d, sclk_q;
    logic [7:0] data_d, data_q, data_out_d, data_out_q;
    logic dio_out_d;
    logic [2:0] ctr_d, ctr_q;

    // output read data if we're reading
    assign data_out = data_out_q;

    // we're busy if we're not idle
    assign busy = cur_state != S_IDLE;

    // tick the clock if we're transfering data
    assign sclk = ~((~sclk_q[CLK_DIV1]) & (cur_state == S_TRANSFER));

    always_comb begin
        sclk_d = sclk_q;
        data_d = data_q;
        dio_out_d = dio_out;
        ctr_d = ctr_q;
        data_out_d = data_out_q;
        next_state = cur_state;

        case(cur_state)
            S_IDLE: begin
                sclk_d = 0;
                if (data_latch) begin
                    // if we're reading, set to zero, otherwise latch in
                    // data to send
                    data_d = rw ? data_in : 8'b0;
                    next_state = S_WAIT;
                end
            end

            S_WAIT: begin
                sclk_d = sclk_q + 1;
                // wait till we're halfway into clock pulse
                if (sclk_q == {1'b0, {CLK_DIV1{1'b1}}}) begin
                    sclk_d = 0;
                    next_state = S_TRANSFER;
                end
            end

            S_TRANSFER: begin
                sclk_d = sclk_q + 1;
                if (sclk_q == 0) begin
                    // start of clock pulse, output MSB
                    dio_out_d = data_q[0];

                end else if (sclk_q == {1'b0, {CLK_DIV1{1'b1}}}) begin
                    // halfway through pulse, read from device
                    data_d = {dio_in, data_q[7:1]};

                end else if (&sclk_q) begin
                    // end of pulse, tick the counter
                    ctr_d = ctr_q + 1;

                    if (&ctr_q) begin
                        // last bit sent, switch back to idle
                        // and output any data recieved
                        next_state = S_IDLE;
                        data_out_d = data_q;

                        dio_out_d = 0;
                    end
                end
            end

            default:
                next_state = S_IDLE;
        endcase
    end

    always_ff @(posedge clk) begin
        if (rst) begin
            cur_state <= S_IDLE;
            sclk_q <= 0;
            ctr_q <= 0;
            dio_out <= 0;
            data_q <= 0;
            data_out_q <= 0;
        end
        else begin
            cur_state <= next_state;
            sclk_q <= sclk_d;
            ctr_q <= ctr_d;
            dio_out <= dio_out_d;
            data_q <= data_d;
            data_out_q <= data_out_d;
        end
    end
endmodule
