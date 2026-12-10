`timescale 1ns / 1ps
`default_nettype none

module tone_generator (
    input  logic        axis_clk,
    input  logic        axis_resetn,
    
    output logic        tx_axis_s_valid,
    output logic [31:0] tx_axis_s_data,
    output logic        tx_axis_s_last,
    input  logic        tx_axis_s_ready
);


    localparam PHASE_INC = 32'd31754738;

    typedef logic signed [23:0] sines_t [0:255];

    function automatic sines_t calc_sine_table();
        sines_t ret;

        for (int i = 0; i < 256; i++) begin
            automatic real angle = 2.0 * 3.14159265358979323846 * $itor(i) / 256.0;
            automatic real sin_val = $sin(angle);
            automatic int scaled = $rtoi(sin_val * 8388607.0);
            ret[i] = scaled[23:0];
        end

        return ret;
    endfunction
    
    localparam sines_t sine_table = calc_sine_table();
    
    logic [31:0] phase_acc;
    always_ff @(posedge axis_clk) begin
        if (!axis_resetn)
            phase_acc <= 32'd0;
        else
            phase_acc <= phase_acc + PHASE_INC;
    end

    logic signed [23:0] current_sample;
    assign current_sample = sine_table[phase_acc[31:24]];

    typedef enum {IDLE, SEND_LEFT, SEND_RIGHT} state_t;
    state_t state;
    
    always_ff @(posedge axis_clk) begin
        if (!axis_resetn) begin
            state <= IDLE;
            tx_axis_s_valid <= 1'b0;
            tx_axis_s_last <= 1'b0;
            tx_axis_s_data <= 32'd0;
        end else begin
            case (state)
                IDLE: begin
                    tx_axis_s_valid <= 1'b0;
                    tx_axis_s_last <= 1'b0;
                    if (tx_axis_s_ready) begin
                        tx_axis_s_data <= {current_sample, 8'b0};
                        tx_axis_s_valid <= 1'b1;
                        tx_axis_s_last <= 1'b0;
                        state <= SEND_LEFT;
                    end
                end
                
                SEND_LEFT: begin
                    if (tx_axis_s_ready) begin
                        tx_axis_s_data <= {current_sample, 8'b0};
                        tx_axis_s_valid <= 1'b1;
                        tx_axis_s_last <= 1'b1; 
                        state <= SEND_RIGHT;
                    end
                end
                
                SEND_RIGHT: begin
                    if (tx_axis_s_ready) begin
                        tx_axis_s_valid <= 1'b0;
                        tx_axis_s_last <= 1'b0;
                        state <= IDLE;
                    end
                end
            endcase
        end
    end

endmodule
