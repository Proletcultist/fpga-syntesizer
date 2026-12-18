module key_debouncer #(
    parameter int WIDTH = 8,
    parameter int DEBOUNCE_CYCLES = 750_000
) (
    input  logic             clk,
    input  logic             rst,
    input  logic [WIDTH-1:0] raw_in,
    output logic [WIDTH-1:0] clean_out
);

    localparam int CNT_W = $clog2(DEBOUNCE_CYCLES + 1);

    logic [WIDTH-1:0] last_raw;
    logic [CNT_W-1:0] cnt;

    always_ff @(posedge clk) begin
        if (rst) begin
            last_raw  <= '0;
            clean_out <= '0;
            cnt       <= '0;
        end else if (raw_in != last_raw) begin
            last_raw <= raw_in;
            cnt      <= '0;
        end else if (cnt < CNT_W'(DEBOUNCE_CYCLES)) begin
            cnt <= cnt + 1'b1;
        end else begin
            clean_out <= last_raw;
        end
    end

endmodule
