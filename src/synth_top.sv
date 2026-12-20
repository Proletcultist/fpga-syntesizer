(* blackbox *)
module IOBUF (
    output O,
    inout  IO,
    input  I,
    input  OEN
);
endmodule

module synth_top #(
    parameter int CLK_FREQ_HZ = 27_000_000,
    parameter int MAX_SLOTS   = 32
) (
    input  logic clk,
    input  logic rst,

    output logic tm8_cs,
    output logic tm8_clk,
    inout  wire  tm8_dio,

    output logic tm16_cs,
    output logic tm16_clk,
    inout  wire  tm16_dio,

    output logic tx_mclk,
    output logic tx_lrck,
    output logic tx_sclk,
    output logic tx_sdout
);

    logic tm8_dio_in,  tm8_dio_out,  tm8_rw;
    logic tm16_dio_in, tm16_dio_out, tm16_rw;

    IOBUF u_iobuf_8b (
        .IO  (tm8_dio),
        .O   (tm8_dio_in),
        .I   (tm8_dio_out),
        .OEN (~tm8_rw)
    );

    IOBUF u_iobuf_16b (
        .IO  (tm16_dio),
        .O   (tm16_dio_in),
        .I   (tm16_dio_out),
        .OEN (~tm16_rw)
    );

    // tm1638 controllers
    logic [7:0][7:0] digits_8b;
    logic            ready_8b;
    logic            busy_8b;
    logic [7:0]      keys_8b_raw, keys_8b, keys_8b_prev;

    logic [7:0][7:0] digits_16b;
    logic            ready_16b;
    logic            busy_16b;
    logic [15:0]     keys_16b_raw, keys_16b;

    logic            note_active;

    tm1638_8_b_led_n_key #(
        .LARSON_CLK_DIV(20)
    ) u_board_8b (
        .clk       (clk),
        .rst       (rst),
        .digits    (digits_8b),
        .ready     (ready_8b),
        .larson_en (note_active),
        .busy      (busy_8b),
        .keys      (keys_8b_raw),
        .tm_cs     (tm8_cs),
        .tm_clk    (tm8_clk),
        .dio_in    (tm8_dio_in),
        .dio_out   (tm8_dio_out),
        .tm_rw     (tm8_rw)
    );

    tm1638_16_b_led_n_key u_board_16b (
        .clk     (clk),
        .rst     (rst),
        .digits  (digits_16b),
        .ready   (ready_16b),
        .busy    (busy_16b),
        .keys    (keys_16b_raw),
        .tm_cs   (tm16_cs),
        .tm_clk  (tm16_clk),
        .dio_in  (tm16_dio_in),
        .dio_out (tm16_dio_out),
        .tm_rw   (tm16_rw)
    );

    key_debouncer #(.WIDTH(8),  .DEBOUNCE_CYCLES(CLK_FREQ_HZ / 66)) u_db_8b (
        .clk       (clk),
        .rst       (rst),
        .raw_in    (keys_8b_raw),
        .clean_out (keys_8b)
    );

    key_debouncer #(.WIDTH(16), .DEBOUNCE_CYCLES(CLK_FREQ_HZ / 66)) u_db_16b (
        .clk       (clk),
        .rst       (rst),
        .raw_in    (keys_16b_raw),
        .clean_out (keys_16b)
    );

    // Buttons mapping
    logic [7:0] keys_8b_rise;
    assign keys_8b_rise = keys_8b & ~keys_8b_prev;

    logic btn_oct_down, btn_oct_up, btn_idle, btn_rec, btn_play;
    assign btn_oct_down = keys_8b_rise[7]; // 8B S1: previous octave
    assign btn_oct_up = keys_8b_rise[6]; // 8B S2: next octave
    assign btn_idle = keys_8b_rise[5]; // 8B S3: Idle mode
    assign btn_rec = keys_8b_rise[4]; // 8B S4: Recording mode
    assign btn_play = keys_8b_rise[3]; // 8B S5: Playing mode

    // Map 16B keys to notes
    logic [6:0] s_keys_16b, s_keys_16b_prev, s_keys_16b_rise;
    assign s_keys_16b = {
        keys_16b[12], // S7 -> B
        keys_16b[10], // S6 -> A
        keys_16b[8], // S5 -> G
        keys_16b[6], // S4 -> F
        keys_16b[4], // S3 -> E
        keys_16b[2], // S2 -> D
        keys_16b[0] // S1 -> C
    };
    assign s_keys_16b_rise = s_keys_16b & ~s_keys_16b_prev;

    // Note and octave state
    typedef enum logic [1:0] {
        MODE_IDLE = 2'd0,
        MODE_REC  = 2'd1,
        MODE_PLAY = 2'd2
    } mode_t;

    mode_t mode;
    logic [2:0] octave;

    function automatic logic [2:0] encode_note(input logic [6:0] btns);
        if (btns[0]) return 3'd0; // S1 -> C
        else if (btns[1]) return 3'd1; // S2 -> D
        else if (btns[2]) return 3'd2; // S3 -> E
        else if (btns[3]) return 3'd3; // S4 -> F
        else if (btns[4]) return 3'd4; // S5 -> G
        else if (btns[5]) return 3'd5; // S6 -> A
        else if (btns[6]) return 3'd6; // S7 -> B
        else return 3'd0;
    endfunction

    logic live_active;
    logic [2:0] live_note;
    logic [2:0] rec_note;

    assign live_active = |s_keys_16b;
    assign live_note = encode_note(s_keys_16b);
    assign rec_note = encode_note(s_keys_16b_rise);

    always_ff @(posedge clk) begin
        if (rst) begin
            mode            <= MODE_IDLE;
            octave          <= 3'd4;
            keys_8b_prev    <= 8'b0;
            s_keys_16b_prev <= 7'b0;
        end else begin
            keys_8b_prev    <= keys_8b;
            s_keys_16b_prev <= s_keys_16b;

            if (btn_idle) begin
                mode <= MODE_IDLE;
            end else if (btn_rec) begin
                mode <= MODE_REC;
            end else if (btn_play) begin
                mode <= MODE_PLAY;
            end

            if (mode != MODE_PLAY) begin
                if (btn_oct_down && (octave > 3'd1)) begin
                    octave <= octave - 3'd1;
                end else if (btn_oct_up && (octave < 3'd6)) begin
                    octave <= octave + 3'd1;
                end
            end
        end
    end

    // Sequence recording/playing
    localparam int SLOT_W = $clog2(MAX_SLOTS + 1);

    logic play_active;
    logic [2:0] play_note;
    logic [2:0] play_octave;
    logic [SLOT_W-1:0] seq_count;
    logic [SLOT_W-1:0] play_step;

    note_recorder #(
        .MAX_SLOTS   (MAX_SLOTS),
        .STEP_CYCLES (CLK_FREQ_HZ / 10 * 4), // 400 ms per note
        .GATE_CYCLES (CLK_FREQ_HZ / 100 * 32) // 320 ms on, 80 ms gap
    ) u_recorder (
        .clk         (clk),
        .rst         (rst),
        .clear       (btn_rec),
        .push        ((mode == MODE_REC) && (|s_keys_16b_rise)),
        .note_in     (rec_note),
        .octave_in   (octave),
        .play_en     (mode == MODE_PLAY),
        .play_active (play_active),
        .play_note   (play_note),
        .play_octave (play_octave),
        .count       (seq_count),
        .play_step   (play_step)
    );

    // Multiplex live vs recorded note/octave
    logic [2:0] active_note;
    logic [2:0] active_octave;

    assign note_active = (mode == MODE_PLAY) ? play_active : live_active;
    assign active_note = (mode == MODE_PLAY) ? play_note : live_note;
    assign active_octave = ((mode == MODE_PLAY) && (seq_count != '0)) ? play_octave : octave;

    melody_player u_melody (
        .clk_in   (clk),
        .en       (note_active),
        .note     (active_note),
        .octave   (active_octave),
        .tx_mclk  (tx_mclk),
        .tx_lrck  (tx_lrck),
        .tx_sclk  (tx_sclk),
        .tx_sdout (tx_sdout)
    );

    // Segments
    localparam logic [7:0]
        SEG_BLK = 8'h00,
        SEG_DSH = 8'h40, // -
        SEG_I   = 8'h30, // I
        SEG_d   = 8'h5E, // d
        SEG_L   = 8'h38, // L
        SEG_E   = 8'h79, // E
        SEG_r   = 8'h50, // r
        SEG_c   = 8'h58, // c
        SEG_P   = 8'h73, // P
        SEG_A   = 8'h77, // A
        SEG_y   = 8'h6E, // y
        SEG_o   = 8'h5C; // o

    function automatic logic [7:0] dec_to_7seg(input logic [3:0] d);
        case (d)
            4'd0: return 8'h3F;
            4'd1: return 8'h06;
            4'd2: return 8'h5B;
            4'd3: return 8'h4F;
            4'd4: return 8'h66;
            4'd5: return 8'h6D;
            4'd6: return 8'h7D;
            4'd7: return 8'h07;
            4'd8: return 8'h7F;
            4'd9: return 8'h6F;
            default: return SEG_BLK;
        endcase
    endfunction

    // 8b display
    mode_t mode_shown_8b;
    logic [2:0] oct_shown_8b;
    logic init_8b;

    always_ff @(posedge clk) begin
        if (rst) begin
            digits_8b     <= '0;
            ready_8b      <= 1'b0;
            mode_shown_8b <= MODE_IDLE;
            oct_shown_8b  <= 3'd0;
            init_8b       <= 1'b1;
        end else begin
            ready_8b <= 1'b0;

            if (!busy_8b && (init_8b || (mode != mode_shown_8b) || (active_octave != oct_shown_8b))) begin
                case (mode)
                    MODE_IDLE: begin
                        digits_8b[0] <= SEG_I;
                        digits_8b[1] <= SEG_d;
                        digits_8b[2] <= SEG_L;
                        digits_8b[3] <= SEG_E;
                    end
                    MODE_REC: begin
                        digits_8b[0] <= SEG_r;
                        digits_8b[1] <= SEG_E;
                        digits_8b[2] <= SEG_c;
                        digits_8b[3] <= SEG_BLK;
                    end
                    MODE_PLAY: begin
                        digits_8b[0] <= SEG_P;
                        digits_8b[1] <= SEG_L;
                        digits_8b[2] <= SEG_A;
                        digits_8b[3] <= SEG_y;
                    end
                    default: begin
                        digits_8b[0] <= SEG_BLK;
                        digits_8b[1] <= SEG_BLK;
                        digits_8b[2] <= SEG_BLK;
                        digits_8b[3] <= SEG_BLK;
                    end
                endcase

                digits_8b[4]  <= SEG_BLK;
                digits_8b[5]  <= SEG_BLK;
                digits_8b[6]  <= SEG_o;
                digits_8b[7]  <= dec_to_7seg({1'b0, active_octave});

                mode_shown_8b <= mode;
                oct_shown_8b  <= active_octave;
                init_8b       <= 1'b0;
                ready_8b      <= 1'b1;
            end
        end
    end

    // 16B display
    logic [SLOT_W-1:0] left_num;
    logic [3:0] left_tens, left_ones;

    assign left_num = (mode == MODE_PLAY) ? play_step : seq_count;
    assign left_tens = 4'(left_num / 10);
    assign left_ones = 4'(left_num % 10);

    logic              note_active_shown;
    logic [2:0]        note_shown;
    mode_t             mode_shown_16b;
    logic              init_16b;
    logic [SLOT_W-1:0] left_num_shown;

    always_ff @(posedge clk) begin
        if (rst) begin
            digits_16b        <= '0;
            ready_16b         <= 1'b0;
            note_active_shown <= 1'b0;
            note_shown        <= 3'd0;
            mode_shown_16b    <= MODE_IDLE;
            init_16b          <= 1'b1;
            left_num_shown    <= '0;
        end else begin
            ready_16b <= 1'b0;

            if (!busy_16b && (init_16b ||
                              (note_active != note_active_shown) ||
                              (active_note != note_shown) ||
                              (mode        != mode_shown_16b) ||
                              (left_num    != left_num_shown))) begin
                if (mode == MODE_IDLE) begin
                    digits_16b[0] <= SEG_BLK;
                    digits_16b[1] <= SEG_BLK;
                end else begin
                    digits_16b[0] <= dec_to_7seg(left_tens);
                    digits_16b[1] <= dec_to_7seg(left_ones);
                end

                digits_16b[2] <= SEG_BLK;
                digits_16b[3] <= SEG_BLK;
                digits_16b[4] <= SEG_BLK;
                digits_16b[5] <= SEG_BLK;
                digits_16b[6] <= SEG_BLK;
                digits_16b[7] <= note_active ? dec_to_7seg({1'b0, active_note} + 4'd1) : SEG_DSH;

                note_active_shown <= note_active;
                note_shown        <= active_note;
                mode_shown_16b    <= mode;
                init_16b          <= 1'b0;
                ready_16b         <= 1'b1;
                left_num_shown    <= left_num;
            end
        end
    end

endmodule
