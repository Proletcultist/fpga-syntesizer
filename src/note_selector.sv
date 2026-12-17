`timescale 1ns / 1ps
`default_nettype none

module note_selector (
    input  logic [2:0] octave,  //Текущая октава C4 - первая
    input  logic [2:0] note,   // 0=C(до), 1=D(ре), 2=E(ми), 3=F(фа), 4=G(соль), 5=A(ля), 6=B(си)
    output logic [9:0] threshold
);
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
    assign threshold = (octave >= 3'd4) ? 
                       (base_threshold >> (octave - 3'd4)) : 
                       (base_threshold << (3'd4 - octave));
endmodule

`default_nettype wire