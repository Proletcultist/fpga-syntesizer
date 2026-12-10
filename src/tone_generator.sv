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

    logic signed [23:0] sine_table [0:255];

    initial begin
        sine_table[0]   = 24'sd0;
        sine_table[1]   = 24'sd206158;
        sine_table[2]   = 24'sd412299;
        sine_table[3]   = 24'sd618405;
        sine_table[4]   = 24'sd824458;
        sine_table[5]   = 24'sd1030440;
        sine_table[6]   = 24'sd1236333;
        sine_table[7]   = 24'sd1442119;
        sine_table[8]   = 24'sd1647780;
        sine_table[9]   = 24'sd1853298;
        sine_table[10]  = 24'sd2058655;
        sine_table[11]  = 24'sd2263833;
        sine_table[12]  = 24'sd2468814;
        sine_table[13]  = 24'sd2673580;
        sine_table[14]  = 24'sd2878113;
        sine_table[15]  = 24'sd3082395;
        sine_table[16]  = 24'sd3286408;
        sine_table[17]  = 24'sd3490134;
        sine_table[18]  = 24'sd3693555;
        sine_table[19]  = 24'sd3896653;
        sine_table[20]  = 24'sd4099410;
        sine_table[21]  = 24'sd4301808;
        sine_table[22]  = 24'sd4503829;
        sine_table[23]  = 24'sd4705455;
        sine_table[24]  = 24'sd4906668;
        sine_table[25]  = 24'sd5107450;
        sine_table[26]  = 24'sd5307783;
        sine_table[27]  = 24'sd5507649;
        sine_table[28]  = 24'sd5707030;
        sine_table[29]  = 24'sd5905908;
        sine_table[30]  = 24'sd6104265;
        sine_table[31]  = 24'sd6302083;
        sine_table[32]  = 24'sd6499344;
        sine_table[33]  = 24'sd6696030;
        sine_table[34]  = 24'sd6892123;
        sine_table[35]  = 24'sd7087605;
        sine_table[36]  = 24'sd7282458;
        sine_table[37]  = 24'sd7476664;
        sine_table[38]  = 24'sd7670205;
        sine_table[39]  = 24'sd7863063;
        sine_table[40]  = 24'sd8055220;
        sine_table[41]  = 24'sd8246658;
        sine_table[42]  = 24'sd8437359;
        sine_table[43]  = 24'sd8627305;
        sine_table[44]  = 24'sd8816478;
        sine_table[45]  = 24'sd9004860;
        sine_table[46]  = 24'sd9192433;
        sine_table[47]  = 24'sd9379179;
        sine_table[48]  = 24'sd9565080;
        sine_table[49]  = 24'sd9750118;
        sine_table[50]  = 24'sd9934275;
        sine_table[51]  = 24'sd10117533;
        sine_table[52]  = 24'sd10299874;
        sine_table[53]  = 24'sd10481280;
        sine_table[54]  = 24'sd10661733;
        sine_table[55]  = 24'sd10841215;
        sine_table[56]  = 24'sd11019708;
        sine_table[57]  = 24'sd11197194;
        sine_table[58]  = 24'sd11373655;
        sine_table[59]  = 24'sd11549073;
        sine_table[60]  = 24'sd11723430;
        sine_table[61]  = 24'sd11896708;
        sine_table[62]  = 24'sd12068889;
        sine_table[63]  = 24'sd12239955;
        sine_table[64]  = 24'sd12409888;
        sine_table[65]  = 24'sd12578670;
        sine_table[66]  = 24'sd12746283;
        sine_table[67]  = 24'sd12912709;
        sine_table[68]  = 24'sd13077930;
        sine_table[69]  = 24'sd13241928;
        sine_table[70]  = 24'sd13404685;
        sine_table[71]  = 24'sd13566183;
        sine_table[72]  = 24'sd13726404;
        sine_table[73]  = 24'sd13885330;
        sine_table[74]  = 24'sd14042943;
        sine_table[75]  = 24'sd14199225;
        sine_table[76]  = 24'sd14354158;
        sine_table[77]  = 24'sd14507724;
        sine_table[78]  = 24'sd14659905;
        sine_table[79]  = 24'sd14810683;
        sine_table[80]  = 24'sd14960040;
        sine_table[81]  = 24'sd15107958;
        sine_table[82]  = 24'sd15254419;
        sine_table[83]  = 24'sd15399405;
        sine_table[84]  = 24'sd15542898;
        sine_table[85]  = 24'sd15684880;
        sine_table[86]  = 24'sd15825333;
        sine_table[87]  = 24'sd15964239;
        sine_table[88]  = 24'sd16101580;
        sine_table[89]  = 24'sd16237338;
        sine_table[90]  = 24'sd16371495;
        sine_table[91]  = 24'sd16504033;
        sine_table[92]  = 24'sd16634934;
        sine_table[93]  = 24'sd16764180;
        sine_table[94]  = 24'sd16891753;
        sine_table[95]  = 24'sd17017635;
        sine_table[96]  = 24'sd17141808;
        sine_table[97]  = 24'sd17264254;
        sine_table[98]  = 24'sd17384955;
        sine_table[99]  = 24'sd17503893;
        sine_table[100] = 24'sd17621050;
        sine_table[101] = 24'sd17736408;
        sine_table[102] = 24'sd17849949;
        sine_table[103] = 24'sd17961655;
        sine_table[104] = 24'sd18071508;
        sine_table[105] = 24'sd18179490;
        sine_table[106] = 24'sd18285583;
        sine_table[107] = 24'sd18389769;
        sine_table[108] = 24'sd18492030;
        sine_table[109] = 24'sd18592348;
        sine_table[110] = 24'sd18690705;
        sine_table[111] = 24'sd18787083;
        sine_table[112] = 24'sd18881464;
        sine_table[113] = 24'sd18973830;
        sine_table[114] = 24'sd19064163;
        sine_table[115] = 24'sd19152445;
        sine_table[116] = 24'sd19238658;
        sine_table[117] = 24'sd19322784;
        sine_table[118] = 24'sd19404805;
        sine_table[119] = 24'sd19484703;
        sine_table[120] = 24'sd19562460;
        sine_table[121] = 24'sd19638058;
        sine_table[122] = 24'sd19711479;
        sine_table[123] = 24'sd19782705;
        sine_table[124] = 24'sd19851718;
        sine_table[125] = 24'sd19918500;
        sine_table[126] = 24'sd19983033;
        sine_table[127] = 24'sd20045299;
        sine_table[128] = -24'sd20105280;
        sine_table[129] = -24'sd20162958;
        sine_table[130] = -24'sd20218315;
        sine_table[131] = -24'sd20271333;
        sine_table[132] = -24'sd20321995;
        sine_table[133] = -24'sd20370285;
        sine_table[134] = -24'sd20416188;
        sine_table[135] = -24'sd20459688;
        sine_table[136] = -24'sd20500770;
        sine_table[137] = -24'sd20539418;
        sine_table[138] = -24'sd20575618;
        sine_table[139] = -24'sd20609355;
        sine_table[140] = -24'sd20640615;
        sine_table[141] = -24'sd20669385;
        sine_table[142] = -24'sd20695650;
        sine_table[143] = -24'sd20719398;
        sine_table[144] = -24'sd20740615;
        sine_table[145] = -24'sd20759288;
        sine_table[146] = -24'sd20775405;
        sine_table[147] = -24'sd20788953;
        sine_table[148] = -24'sd20799920;
        sine_table[149] = -24'sd20808295;
        sine_table[150] = -24'sd20814065;
        sine_table[151] = -24'sd20817218;
        sine_table[152] = -24'sd20817745;
        sine_table[153] = -24'sd20815635;
        sine_table[154] = -24'sd20810878;
        sine_table[155] = -24'sd20803465;
        sine_table[156] = -24'sd20793385;
        sine_table[157] = -24'sd20780630;
        sine_table[158] = -24'sd20765190;
        sine_table[159] = -24'sd20747058;
        sine_table[160] = -24'sd20726225;
        sine_table[161] = -24'sd20702685;
        sine_table[162] = -24'sd20676430;
        sine_table[163] = -24'sd20647455;
        sine_table[164] = -24'sd20615755;
        sine_table[165] = -24'sd20581325;
        sine_table[166] = -24'sd20544160;
        sine_table[167] = -24'sd20504255;
        sine_table[168] = -24'sd20461605;
        sine_table[169] = -24'sd20416205;
        sine_table[170] = -24'sd20368055;
        sine_table[171] = -24'sd20317150;
        sine_table[172] = -24'sd20263485;
        sine_table[173] = -24'sd20207060;
        sine_table[174] = -24'sd20147870;
        sine_table[175] = -24'sd20085915;
        sine_table[176] = -24'sd20021190;
        sine_table[177] = -24'sd19953695;
        sine_table[178] = -24'sd19883430;
        sine_table[179] = -24'sd19810390;
        sine_table[180] = -24'sd19734575;
        sine_table[181] = -24'sd19655985;
        sine_table[182] = -24'sd19574620;
        sine_table[183] = -24'sd19490480;
        sine_table[184] = -24'sd19403565;
        sine_table[185] = -24'sd19313875;
        sine_table[186] = -24'sd19221410;
        sine_table[187] = -24'sd19126170;
        sine_table[188] = -24'sd19028155;
        sine_table[189] = -24'sd18927365;
        sine_table[190] = -24'sd18823800;
        sine_table[191] = -24'sd18717460;
        sine_table[192] = -24'sd18608345;
        sine_table[193] = -24'sd18496455;
        sine_table[194] = -24'sd18381790;
        sine_table[195] = -24'sd18264350;
        sine_table[196] = -24'sd18144135;
        sine_table[197] = -24'sd18021145;
        sine_table[198] = -24'sd17895380;
        sine_table[199] = -24'sd17766840;
        sine_table[200] = -24'sd17635525;
        sine_table[201] = -24'sd17501435;
        sine_table[202] = -24'sd17364570;
        sine_table[203] = -24'sd17224930;
        sine_table[204] = -24'sd17082515;
        sine_table[205] = -24'sd16937325;
        sine_table[206] = -24'sd16789360;
        sine_table[207] = -24'sd16638620;
        sine_table[208] = -24'sd16485105;
        sine_table[209] = -24'sd16328815;
        sine_table[210] = -24'sd16169750;
        sine_table[211] = -24'sd16007910;
        sine_table[212] = -24'sd15843295;
        sine_table[213] = -24'sd15675905;
        sine_table[214] = -24'sd15505740;
        sine_table[215] = -24'sd15332800;
        sine_table[216] = -24'sd15157085;
        sine_table[217] = -24'sd14978595;
        sine_table[218] = -24'sd14797330;
        sine_table[219] = -24'sd14613290;
        sine_table[220] = -24'sd14426475;
        sine_table[221] = -24'sd14236885;
        sine_table[222] = -24'sd14044520;
        sine_table[223] = -24'sd13849380;
        sine_table[224] = -24'sd13651465;
        sine_table[225] = -24'sd13450775;
        sine_table[226] = -24'sd13247310;
        sine_table[227] = -24'sd13041070;
        sine_table[228] = -24'sd12832055;
        sine_table[229] = -24'sd12620265;
        sine_table[230] = -24'sd12405700;
        sine_table[231] = -24'sd12188360;
        sine_table[232] = -24'sd11968245;
        sine_table[233] = -24'sd11745355;
        sine_table[234] = -24'sd11519690;
        sine_table[235] = -24'sd11291250;
        sine_table[236] = -24'sd11060035;
        sine_table[237] = -24'sd10826045;
        sine_table[238] = -24'sd10589280;
        sine_table[239] = -24'sd10349740;
        sine_table[240] = -24'sd10107425;
        sine_table[241] = -24'sd9862335;
        sine_table[242] = -24'sd9614470;
        sine_table[243] = -24'sd9363830;
        sine_table[244] = -24'sd9110415;
        sine_table[245] = -24'sd8854225;
        sine_table[246] = -24'sd8595260;
        sine_table[247] = -24'sd8333520;
        sine_table[248] = -24'sd8069005;
        sine_table[249] = -24'sd7801715;
        sine_table[250] = -24'sd7531650;
        sine_table[251] = -24'sd7258810;
        sine_table[252] = -24'sd6983195;
        sine_table[253] = -24'sd6704805;
        sine_table[254] = -24'sd6423640;
        sine_table[255] = -24'sd6139700;
    end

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