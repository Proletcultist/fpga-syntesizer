module note_recorder #(
    parameter int MAX_SLOTS     = 32,
    parameter int STEP_CYCLES   = 20_000_000,
    parameter int GATE_CYCLES   = 16_000_000
) (
    input logic clk,
    input logic rst,

    input  logic clear,
    input  logic push,
    input  logic [6:0] btn_in, // Buttons state to record

    input  logic play_en,
    output logic [6:0] play_btns, // Simulated buttons press

    output logic [$clog2(MAX_SLOTS+1)-1:0] count, // Number of stored slots 
    output logic [$clog2(MAX_SLOTS+1)-1:0] play_step // Current step
);

    localparam int CNT_W = $clog2(MAX_SLOTS + 1);
    localparam int PTR_W = $clog2(MAX_SLOTS);
    localparam int TIMER_W = $clog2(STEP_CYCLES + 1);

    logic [6:0] slots [0:MAX_SLOTS-1];
    logic [PTR_W-1:0] read_ptr;
    logic [TIMER_W-1:0] beat_timer;
    logic play_en_prev;

    always_comb begin
        if (play_en && (count != '0) && (beat_timer < TIMER_W'(GATE_CYCLES))) begin
            play_btns = slots[read_ptr];
        end else begin
            play_btns = 7'b0;
        end
    end

    always_ff @(posedge clk) begin
        if (rst) begin
            count        <= '0;
            read_ptr     <= '0;
            play_step    <= '0;
            beat_timer   <= '0;
            play_en_prev <= 1'b0;
            for (int i = 0; i < MAX_SLOTS; i++) begin
                slots[i] <= 7'b0;
            end
        end else begin
            play_en_prev <= play_en;

            if (clear) begin
                count <= '0;
            end else if (push) begin
                slots[0] <= btn_in;
                for (int i = 1; i < MAX_SLOTS; i++) begin
                    slots[i] <= slots[i-1];
                end
                if (count < CNT_W'(MAX_SLOTS)) begin
                    count <= count + 1'b1;
                end
            end

            if (!play_en || (count == '0)) begin
                beat_timer <= '0;
                play_step <= '0;
                read_ptr <= (count != '0) ? PTR_W'(count - 1'b1) : '0;
            end else if (!play_en_prev) begin
                beat_timer <= '0;
                read_ptr <= PTR_W'(count - 1'b1);
                play_step <= CNT_W'(1);
            end else if (beat_timer == TIMER_W'(STEP_CYCLES - 1)) begin
                beat_timer <= '0;
                if (read_ptr == '0) begin
                    read_ptr <= PTR_W'(count - 1'b1);
                    play_step <= CNT_W'(1);
                end else begin
                    read_ptr <= read_ptr - 1'b1;
                    play_step <= play_step + 1'b1;
                end
            end else begin
                beat_timer <= beat_timer + 1'b1;
            end
        end
    end

endmodule
