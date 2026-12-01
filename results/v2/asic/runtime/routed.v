module siliconlm_dot (clk,
    result,
    row,
    signs,
    x);
 input clk;
 output [11:0] result;
 input [2:0] row;
 input [63:0] signs;
 input [63:0] x;

 wire _000_;
 wire _001_;
 wire _002_;
 wire _003_;
 wire _004_;
 wire _005_;
 wire _006_;
 wire _007_;
 wire _008_;
 wire _009_;
 wire _010_;
 wire _011_;
 wire _012_;
 wire _013_;
 wire _014_;
 wire _015_;
 wire _016_;
 wire _017_;
 wire _018_;
 wire _019_;
 wire _020_;
 wire _021_;
 wire _022_;
 wire _023_;
 wire _024_;
 wire _025_;
 wire _026_;
 wire _027_;
 wire _028_;
 wire _029_;
 wire _030_;
 wire _031_;
 wire _032_;
 wire _033_;
 wire _034_;
 wire _035_;
 wire _036_;
 wire _037_;
 wire _038_;
 wire _039_;
 wire _040_;
 wire _041_;
 wire _042_;
 wire _043_;
 wire _044_;
 wire _045_;
 wire _046_;
 wire _047_;
 wire _048_;
 wire _049_;
 wire _050_;
 wire _051_;
 wire _052_;
 wire _053_;
 wire _054_;
 wire _055_;
 wire _060_;
 wire _061_;
 wire _063_;
 wire _065_;
 wire _066_;
 wire _067_;
 wire _068_;
 wire _069_;
 wire _070_;
 wire _071_;
 wire _072_;
 wire _073_;
 wire _074_;
 wire _075_;
 wire _076_;
 wire _077_;
 wire _078_;
 wire _079_;
 wire _080_;
 wire _081_;
 wire _083_;
 wire _084_;
 wire _085_;
 wire _086_;
 wire _087_;
 wire _088_;
 wire _089_;
 wire _090_;
 wire _091_;
 wire _092_;
 wire _093_;
 wire _094_;
 wire _095_;
 wire _096_;
 wire _097_;
 wire _098_;
 wire _099_;
 wire _100_;
 wire _101_;
 wire _103_;
 wire _104_;
 wire _105_;
 wire _106_;
 wire _107_;
 wire _108_;
 wire _109_;
 wire _110_;
 wire _111_;
 wire _112_;
 wire _113_;
 wire _114_;
 wire _115_;
 wire _116_;
 wire _117_;
 wire _118_;
 wire _119_;
 wire _121_;
 wire _122_;
 wire _123_;
 wire _124_;
 wire _125_;
 wire _126_;
 wire _127_;
 wire _128_;
 wire _129_;
 wire _130_;
 wire _131_;
 wire _132_;
 wire _133_;
 wire _134_;
 wire _135_;
 wire _136_;
 wire _137_;
 wire _139_;
 wire _140_;
 wire _141_;
 wire _142_;
 wire _143_;
 wire _144_;
 wire _145_;
 wire _146_;
 wire _147_;
 wire _148_;
 wire _149_;
 wire _150_;
 wire _151_;
 wire _152_;
 wire _153_;
 wire _154_;
 wire _155_;
 wire _156_;
 wire _157_;
 wire _158_;
 wire _159_;
 wire _161_;
 wire _162_;
 wire _163_;
 wire _164_;
 wire _165_;
 wire _166_;
 wire _167_;
 wire _168_;
 wire _169_;
 wire _170_;
 wire _171_;
 wire _172_;
 wire _173_;
 wire _174_;
 wire _175_;
 wire _176_;
 wire _177_;
 wire _179_;
 wire _180_;
 wire _181_;
 wire _182_;
 wire _183_;
 wire _184_;
 wire _185_;
 wire _186_;
 wire _187_;
 wire _188_;
 wire _189_;
 wire _190_;
 wire _191_;
 wire _192_;
 wire _193_;
 wire _194_;
 wire _195_;
 wire _197_;
 wire _198_;
 wire _199_;
 wire _200_;
 wire _201_;
 wire _202_;
 wire _203_;
 wire _204_;
 wire _205_;
 wire _206_;
 wire _207_;
 wire _208_;
 wire _209_;
 wire _210_;
 wire _211_;
 wire _212_;
 wire _213_;
 wire _214_;
 wire _215_;
 wire _216_;
 wire _217_;
 wire _218_;
 wire _219_;
 wire _220_;
 wire _221_;
 wire _222_;
 wire _223_;
 wire _224_;
 wire _225_;
 wire _226_;
 wire _227_;
 wire _228_;
 wire _229_;
 wire _230_;
 wire _231_;
 wire _232_;
 wire _233_;
 wire _234_;
 wire _235_;
 wire _236_;
 wire _237_;
 wire _238_;
 wire _239_;
 wire _240_;
 wire _241_;
 wire _242_;
 wire _243_;
 wire _244_;
 wire _245_;
 wire _246_;
 wire _247_;
 wire _248_;
 wire _249_;
 wire _250_;
 wire _251_;
 wire _252_;
 wire _253_;
 wire _254_;
 wire _255_;
 wire _256_;
 wire _257_;
 wire _258_;
 wire _259_;
 wire _260_;
 wire _261_;
 wire _262_;
 wire _263_;
 wire _264_;
 wire _265_;
 wire _266_;
 wire _267_;
 wire _268_;
 wire _269_;
 wire _270_;
 wire _271_;
 wire _272_;
 wire _273_;
 wire _274_;
 wire _275_;
 wire _276_;
 wire _277_;
 wire _278_;
 wire _279_;
 wire _280_;
 wire _281_;
 wire _282_;
 wire _283_;
 wire _284_;
 wire _285_;
 wire _286_;
 wire _287_;
 wire _288_;
 wire _289_;
 wire _290_;
 wire _291_;
 wire _292_;
 wire _293_;
 wire _294_;
 wire _295_;
 wire _296_;
 wire _297_;
 wire _298_;
 wire _299_;
 wire _300_;
 wire _301_;
 wire _302_;
 wire _303_;
 wire _304_;
 wire _305_;
 wire _306_;
 wire _307_;
 wire _308_;
 wire _309_;
 wire _310_;
 wire _311_;
 wire _312_;
 wire _313_;
 wire _314_;
 wire _315_;
 wire _316_;
 wire _317_;
 wire _318_;
 wire _319_;
 wire _320_;
 wire _321_;
 wire _322_;
 wire _323_;
 wire _324_;
 wire _325_;
 wire _326_;
 wire _327_;
 wire _328_;
 wire _329_;
 wire _330_;
 wire _331_;
 wire _332_;
 wire _333_;
 wire _334_;
 wire _335_;
 wire _336_;
 wire _337_;
 wire _338_;
 wire _339_;
 wire _340_;
 wire _341_;
 wire _342_;
 wire _343_;
 wire _344_;
 wire _345_;
 wire _346_;
 wire _347_;
 wire _348_;
 wire _349_;
 wire _350_;
 wire _351_;
 wire _352_;
 wire _353_;
 wire _354_;
 wire _355_;
 wire _356_;
 wire _357_;
 wire _358_;
 wire _359_;
 wire _360_;
 wire _361_;
 wire _362_;
 wire _363_;
 wire \dot.activations[0] ;
 wire \dot.activations[10] ;
 wire \dot.activations[11] ;
 wire \dot.activations[12] ;
 wire \dot.activations[13] ;
 wire \dot.activations[14] ;
 wire \dot.activations[15] ;
 wire \dot.activations[16] ;
 wire \dot.activations[17] ;
 wire \dot.activations[18] ;
 wire \dot.activations[19] ;
 wire \dot.activations[1] ;
 wire \dot.activations[20] ;
 wire \dot.activations[21] ;
 wire \dot.activations[22] ;
 wire \dot.activations[23] ;
 wire \dot.activations[24] ;
 wire \dot.activations[25] ;
 wire \dot.activations[26] ;
 wire \dot.activations[27] ;
 wire \dot.activations[28] ;
 wire \dot.activations[29] ;
 wire \dot.activations[2] ;
 wire \dot.activations[30] ;
 wire \dot.activations[31] ;
 wire \dot.activations[32] ;
 wire \dot.activations[33] ;
 wire \dot.activations[34] ;
 wire \dot.activations[35] ;
 wire \dot.activations[36] ;
 wire \dot.activations[37] ;
 wire \dot.activations[38] ;
 wire \dot.activations[39] ;
 wire \dot.activations[3] ;
 wire \dot.activations[40] ;
 wire \dot.activations[41] ;
 wire \dot.activations[42] ;
 wire \dot.activations[43] ;
 wire \dot.activations[44] ;
 wire \dot.activations[45] ;
 wire \dot.activations[46] ;
 wire \dot.activations[47] ;
 wire \dot.activations[48] ;
 wire \dot.activations[49] ;
 wire \dot.activations[4] ;
 wire \dot.activations[50] ;
 wire \dot.activations[51] ;
 wire \dot.activations[52] ;
 wire \dot.activations[53] ;
 wire \dot.activations[54] ;
 wire \dot.activations[55] ;
 wire \dot.activations[56] ;
 wire \dot.activations[57] ;
 wire \dot.activations[58] ;
 wire \dot.activations[59] ;
 wire \dot.activations[5] ;
 wire \dot.activations[60] ;
 wire \dot.activations[61] ;
 wire \dot.activations[62] ;
 wire \dot.activations[63] ;
 wire \dot.activations[6] ;
 wire \dot.activations[7] ;
 wire \dot.activations[8] ;
 wire \dot.activations[9] ;
 wire \dot.sum[0] ;
 wire \dot.sum[10] ;
 wire \dot.sum[11] ;
 wire \dot.sum[1] ;
 wire \dot.sum[2] ;
 wire \dot.sum[3] ;
 wire \dot.sum[4] ;
 wire \dot.sum[5] ;
 wire \dot.sum[6] ;
 wire \dot.sum[7] ;
 wire \dot.sum[8] ;
 wire \dot.sum[9] ;
 wire \dot.tree[10][10] ;
 wire \dot.tree[10][1] ;
 wire \dot.tree[10][2] ;
 wire \dot.tree[10][3] ;
 wire \dot.tree[10][4] ;
 wire \dot.tree[10][5] ;
 wire \dot.tree[10][6] ;
 wire \dot.tree[10][7] ;
 wire \dot.tree[10][8] ;
 wire \dot.tree[10][9] ;
 wire \dot.tree[11][10] ;
 wire \dot.tree[11][1] ;
 wire \dot.tree[11][2] ;
 wire \dot.tree[11][3] ;
 wire \dot.tree[11][4] ;
 wire \dot.tree[11][5] ;
 wire \dot.tree[11][6] ;
 wire \dot.tree[11][7] ;
 wire \dot.tree[11][8] ;
 wire \dot.tree[11][9] ;
 wire \dot.tree[12][10] ;
 wire \dot.tree[12][1] ;
 wire \dot.tree[12][2] ;
 wire \dot.tree[12][3] ;
 wire \dot.tree[12][4] ;
 wire \dot.tree[12][5] ;
 wire \dot.tree[12][6] ;
 wire \dot.tree[12][7] ;
 wire \dot.tree[12][8] ;
 wire \dot.tree[12][9] ;
 wire \dot.tree[13][10] ;
 wire \dot.tree[13][1] ;
 wire \dot.tree[13][2] ;
 wire \dot.tree[13][3] ;
 wire \dot.tree[13][4] ;
 wire \dot.tree[13][5] ;
 wire \dot.tree[13][6] ;
 wire \dot.tree[13][7] ;
 wire \dot.tree[13][8] ;
 wire \dot.tree[13][9] ;
 wire \dot.tree[14][10] ;
 wire \dot.tree[14][1] ;
 wire \dot.tree[14][2] ;
 wire \dot.tree[14][3] ;
 wire \dot.tree[14][4] ;
 wire \dot.tree[14][5] ;
 wire \dot.tree[14][6] ;
 wire \dot.tree[14][7] ;
 wire \dot.tree[14][8] ;
 wire \dot.tree[14][9] ;
 wire \dot.tree[15][10] ;
 wire \dot.tree[15][1] ;
 wire \dot.tree[15][2] ;
 wire \dot.tree[15][3] ;
 wire \dot.tree[15][4] ;
 wire \dot.tree[15][5] ;
 wire \dot.tree[15][6] ;
 wire \dot.tree[15][7] ;
 wire \dot.tree[15][8] ;
 wire \dot.tree[15][9] ;
 wire \dot.tree[8][10] ;
 wire \dot.tree[8][1] ;
 wire \dot.tree[8][2] ;
 wire \dot.tree[8][3] ;
 wire \dot.tree[8][4] ;
 wire \dot.tree[8][5] ;
 wire \dot.tree[8][6] ;
 wire \dot.tree[8][7] ;
 wire \dot.tree[8][8] ;
 wire \dot.tree[8][9] ;
 wire \dot.tree[9][10] ;
 wire \dot.tree[9][1] ;
 wire \dot.tree[9][2] ;
 wire \dot.tree[9][3] ;
 wire \dot.tree[9][4] ;
 wire \dot.tree[9][5] ;
 wire \dot.tree[9][6] ;
 wire \dot.tree[9][7] ;
 wire \dot.tree[9][8] ;
 wire \dot.tree[9][9] ;
 wire net132;
 wire net133;
 wire net134;
 wire net135;
 wire net136;
 wire net137;
 wire net138;
 wire net139;
 wire net140;
 wire net141;
 wire net142;
 wire net143;
 wire net1;
 wire net2;
 wire net3;
 wire \row_q[0] ;
 wire \row_q[1] ;
 wire \row_q[2] ;
 wire net4;
 wire net5;
 wire net6;
 wire net7;
 wire net8;
 wire net9;
 wire net10;
 wire net11;
 wire net12;
 wire net13;
 wire net14;
 wire net15;
 wire net16;
 wire net17;
 wire net18;
 wire net19;
 wire net20;
 wire net21;
 wire net22;
 wire net23;
 wire net24;
 wire net25;
 wire net26;
 wire net27;
 wire net28;
 wire net29;
 wire net30;
 wire net31;
 wire net32;
 wire net33;
 wire net34;
 wire net35;
 wire net36;
 wire net37;
 wire net38;
 wire net39;
 wire net40;
 wire net41;
 wire net42;
 wire net43;
 wire net44;
 wire net45;
 wire net46;
 wire net47;
 wire net48;
 wire net49;
 wire net50;
 wire net51;
 wire net52;
 wire net53;
 wire net54;
 wire net55;
 wire net56;
 wire net57;
 wire net58;
 wire net59;
 wire net60;
 wire net61;
 wire net62;
 wire net63;
 wire net64;
 wire net65;
 wire net66;
 wire net67;
 wire \signs_q[0] ;
 wire \signs_q[10] ;
 wire \signs_q[11] ;
 wire \signs_q[12] ;
 wire \signs_q[13] ;
 wire \signs_q[14] ;
 wire \signs_q[15] ;
 wire \signs_q[16] ;
 wire \signs_q[17] ;
 wire \signs_q[18] ;
 wire \signs_q[19] ;
 wire \signs_q[1] ;
 wire \signs_q[20] ;
 wire \signs_q[21] ;
 wire \signs_q[22] ;
 wire \signs_q[23] ;
 wire \signs_q[24] ;
 wire \signs_q[25] ;
 wire \signs_q[26] ;
 wire \signs_q[27] ;
 wire \signs_q[28] ;
 wire \signs_q[29] ;
 wire \signs_q[2] ;
 wire \signs_q[30] ;
 wire \signs_q[31] ;
 wire \signs_q[32] ;
 wire \signs_q[33] ;
 wire \signs_q[34] ;
 wire \signs_q[35] ;
 wire \signs_q[36] ;
 wire \signs_q[37] ;
 wire \signs_q[38] ;
 wire \signs_q[39] ;
 wire \signs_q[3] ;
 wire \signs_q[40] ;
 wire \signs_q[41] ;
 wire \signs_q[42] ;
 wire \signs_q[43] ;
 wire \signs_q[44] ;
 wire \signs_q[45] ;
 wire \signs_q[46] ;
 wire \signs_q[47] ;
 wire \signs_q[48] ;
 wire \signs_q[49] ;
 wire \signs_q[4] ;
 wire \signs_q[50] ;
 wire \signs_q[51] ;
 wire \signs_q[52] ;
 wire \signs_q[53] ;
 wire \signs_q[54] ;
 wire \signs_q[55] ;
 wire \signs_q[56] ;
 wire \signs_q[57] ;
 wire \signs_q[58] ;
 wire \signs_q[59] ;
 wire \signs_q[5] ;
 wire \signs_q[60] ;
 wire \signs_q[61] ;
 wire \signs_q[62] ;
 wire \signs_q[63] ;
 wire \signs_q[6] ;
 wire \signs_q[7] ;
 wire \signs_q[8] ;
 wire \signs_q[9] ;
 wire net68;
 wire net69;
 wire net70;
 wire net71;
 wire net72;
 wire net73;
 wire net74;
 wire net75;
 wire net76;
 wire net77;
 wire net78;
 wire net79;
 wire net80;
 wire net81;
 wire net82;
 wire net83;
 wire net84;
 wire net85;
 wire net86;
 wire net87;
 wire net88;
 wire net89;
 wire net90;
 wire net91;
 wire net92;
 wire net93;
 wire net94;
 wire net95;
 wire net96;
 wire net97;
 wire net98;
 wire net99;
 wire net100;
 wire net101;
 wire net102;
 wire net103;
 wire net104;
 wire net105;
 wire net106;
 wire net107;
 wire net108;
 wire net109;
 wire net110;
 wire net111;
 wire net112;
 wire net113;
 wire net114;
 wire net115;
 wire net116;
 wire net117;
 wire net118;
 wire net119;
 wire net120;
 wire net121;
 wire net122;
 wire net123;
 wire net124;
 wire net125;
 wire net126;
 wire net127;
 wire net128;
 wire net129;
 wire net130;
 wire net131;
 wire net148;
 wire net149;
 wire clknet_0_clk;
 wire net147;
 wire net150;
 wire clknet_4_0_0_clk;
 wire clknet_4_1_0_clk;
 wire clknet_4_2_0_clk;
 wire clknet_4_3_0_clk;
 wire clknet_4_4_0_clk;
 wire clknet_4_5_0_clk;
 wire clknet_4_6_0_clk;
 wire clknet_4_7_0_clk;
 wire clknet_4_8_0_clk;
 wire clknet_4_9_0_clk;
 wire clknet_4_10_0_clk;
 wire clknet_4_11_0_clk;
 wire clknet_4_12_0_clk;
 wire clknet_4_13_0_clk;
 wire clknet_4_14_0_clk;
 wire clknet_4_15_0_clk;

 sky130_fd_sc_hd__inv_1 _364_ (.A(\dot.activations[8] ),
    .Y(_013_));
 sky130_fd_sc_hd__inv_1 _365_ (.A(\dot.activations[24] ),
    .Y(_017_));
 sky130_fd_sc_hd__mux4_2 _366_ (.A0(\signs_q[39] ),
    .A1(\signs_q[47] ),
    .A2(\signs_q[55] ),
    .A3(\signs_q[63] ),
    .S0(net150),
    .S1(\row_q[1] ),
    .X(_061_));
 sky130_fd_sc_hd__mux2_2 _368_ (.A0(_047_),
    .A1(\dot.activations[33] ),
    .S(_119_),
    .X(\dot.tree[12][1] ));
 sky130_fd_sc_hd__nor2_1 _369_ (.A(_046_),
    .B(_119_),
    .Y(_121_));
 sky130_fd_sc_hd__xor2_1 _370_ (.A(\dot.activations[34] ),
    .B(_121_),
    .X(\dot.tree[12][2] ));
 sky130_fd_sc_hd__nor3_1 _371_ (.A(\dot.activations[33] ),
    .B(\dot.activations[34] ),
    .C(\dot.activations[32] ),
    .Y(_122_));
 sky130_fd_sc_hd__nor2_1 _372_ (.A(_119_),
    .B(_122_),
    .Y(_123_));
 sky130_fd_sc_hd__xor2_1 _373_ (.A(\dot.activations[35] ),
    .B(_123_),
    .X(\dot.tree[12][3] ));
 sky130_fd_sc_hd__nor2_1 _374_ (.A(\dot.activations[34] ),
    .B(\dot.activations[35] ),
    .Y(_124_));
 sky130_fd_sc_hd__a21oi_1 _375_ (.A1(_046_),
    .A2(_124_),
    .B1(_119_),
    .Y(_125_));
 sky130_fd_sc_hd__xor2_1 _376_ (.A(\dot.activations[36] ),
    .B(_125_),
    .X(\dot.tree[12][4] ));
 sky130_fd_sc_hd__nor4b_1 _378_ (.A(\dot.activations[33] ),
    .B(\dot.activations[36] ),
    .C(\dot.activations[32] ),
    .D_N(_124_),
    .Y(_126_));
 sky130_fd_sc_hd__nor2_1 _379_ (.A(_119_),
    .B(_126_),
    .Y(_127_));
 sky130_fd_sc_hd__xor2_1 _380_ (.A(\dot.activations[37] ),
    .B(_127_),
    .X(\dot.tree[12][5] ));
 sky130_fd_sc_hd__nor2_1 _381_ (.A(\dot.activations[36] ),
    .B(\dot.activations[37] ),
    .Y(_128_));
 sky130_fd_sc_hd__nand3_1 _382_ (.A(_046_),
    .B(_124_),
    .C(_128_),
    .Y(_129_));
 sky130_fd_sc_hd__nand2b_1 _383_ (.A_N(_119_),
    .B(_129_),
    .Y(_130_));
 sky130_fd_sc_hd__xnor2_1 _384_ (.A(\dot.activations[38] ),
    .B(_130_),
    .Y(\dot.tree[12][6] ));
 sky130_fd_sc_hd__nor2_1 _385_ (.A(\dot.activations[37] ),
    .B(\dot.activations[38] ),
    .Y(_131_));
 sky130_fd_sc_hd__a21oi_1 _386_ (.A1(_126_),
    .A2(_131_),
    .B1(_119_),
    .Y(_132_));
 sky130_fd_sc_hd__xor2_1 _387_ (.A(\dot.activations[39] ),
    .B(_132_),
    .X(\dot.tree[12][7] ));
 sky130_fd_sc_hd__mux2_2 _388_ (.A0(_060_),
    .A1(_061_),
    .S(\row_q[2] ),
    .X(_063_));
 sky130_fd_sc_hd__o21bai_1 _389_ (.A1(\dot.activations[38] ),
    .A2(_129_),
    .B1_N(\dot.activations[39] ),
    .Y(_133_));
 sky130_fd_sc_hd__nand2_1 _390_ (.A(\dot.activations[39] ),
    .B(_119_),
    .Y(_134_));
 sky130_fd_sc_hd__o21ai_0 _391_ (.A1(_119_),
    .A2(_133_),
    .B1(_134_),
    .Y(\dot.tree[12][8] ));
 sky130_fd_sc_hd__mux2_2 _392_ (.A0(_132_),
    .A1(_119_),
    .S(\dot.activations[39] ),
    .X(\dot.tree[12][9] ));
 sky130_fd_sc_hd__o21ai_0 _393_ (.A1(_119_),
    .A2(_133_),
    .B1(_134_),
    .Y(\dot.tree[12][10] ));
 sky130_fd_sc_hd__inv_1 _394_ (.A(\dot.activations[25] ),
    .Y(_016_));
 sky130_fd_sc_hd__mux4_2 _395_ (.A0(\signs_q[3] ),
    .A1(\signs_q[11] ),
    .A2(\signs_q[19] ),
    .A3(\signs_q[27] ),
    .S0(net150),
    .S1(\row_q[1] ),
    .X(_135_));
 sky130_fd_sc_hd__mux4_2 _396_ (.A0(\signs_q[35] ),
    .A1(\signs_q[43] ),
    .A2(\signs_q[51] ),
    .A3(\signs_q[59] ),
    .S0(net150),
    .S1(\row_q[1] ),
    .X(_136_));
 sky130_fd_sc_hd__mux2i_1 _397_ (.A0(_135_),
    .A1(_136_),
    .S(\row_q[2] ),
    .Y(_137_));
 sky130_fd_sc_hd__nand2_1 _400_ (.A(_019_),
    .B(net149),
    .Y(_139_));
 sky130_fd_sc_hd__o21ai_0 _401_ (.A1(_016_),
    .A2(net149),
    .B1(_139_),
    .Y(\dot.tree[11][1] ));
 sky130_fd_sc_hd__nand2b_1 _402_ (.A_N(_018_),
    .B(net149),
    .Y(_140_));
 sky130_fd_sc_hd__xnor2_1 _403_ (.A(\dot.activations[26] ),
    .B(_140_),
    .Y(\dot.tree[11][2] ));
 sky130_fd_sc_hd__o31ai_1 _404_ (.A1(\dot.activations[25] ),
    .A2(\dot.activations[26] ),
    .A3(\dot.activations[24] ),
    .B1(net149),
    .Y(_141_));
 sky130_fd_sc_hd__xnor2_1 _405_ (.A(\dot.activations[27] ),
    .B(_141_),
    .Y(\dot.tree[11][3] ));
 sky130_fd_sc_hd__nor2_1 _406_ (.A(\dot.activations[26] ),
    .B(\dot.activations[27] ),
    .Y(_142_));
 sky130_fd_sc_hd__nand2_1 _407_ (.A(_018_),
    .B(_142_),
    .Y(_143_));
 sky130_fd_sc_hd__nand2_1 _408_ (.A(net149),
    .B(_143_),
    .Y(_144_));
 sky130_fd_sc_hd__xnor2_1 _409_ (.A(\dot.activations[28] ),
    .B(_144_),
    .Y(\dot.tree[11][4] ));
 sky130_fd_sc_hd__mux2_2 _410_ (.A0(_011_),
    .A1(\dot.activations[57] ),
    .S(_063_),
    .X(\dot.tree[15][1] ));
 sky130_fd_sc_hd__nor4b_1 _411_ (.A(\dot.activations[25] ),
    .B(\dot.activations[28] ),
    .C(\dot.activations[24] ),
    .D_N(_142_),
    .Y(_145_));
 sky130_fd_sc_hd__nand2b_1 _412_ (.A_N(_145_),
    .B(net149),
    .Y(_146_));
 sky130_fd_sc_hd__xnor2_1 _413_ (.A(\dot.activations[29] ),
    .B(_146_),
    .Y(\dot.tree[11][5] ));
 sky130_fd_sc_hd__or3_1 _414_ (.A(\dot.activations[28] ),
    .B(\dot.activations[29] ),
    .C(_143_),
    .X(_147_));
 sky130_fd_sc_hd__nand2_1 _415_ (.A(net149),
    .B(_147_),
    .Y(_148_));
 sky130_fd_sc_hd__xnor2_1 _416_ (.A(\dot.activations[30] ),
    .B(_148_),
    .Y(\dot.tree[11][6] ));
 sky130_fd_sc_hd__nor2_1 _417_ (.A(\dot.activations[30] ),
    .B(\dot.activations[29] ),
    .Y(_149_));
 sky130_fd_sc_hd__nand2_1 _418_ (.A(_145_),
    .B(_149_),
    .Y(_150_));
 sky130_fd_sc_hd__nand2_1 _419_ (.A(net149),
    .B(_150_),
    .Y(_151_));
 sky130_fd_sc_hd__xnor2_1 _420_ (.A(\dot.activations[31] ),
    .B(_151_),
    .Y(\dot.tree[11][7] ));
 sky130_fd_sc_hd__nor2_1 _421_ (.A(_010_),
    .B(_063_),
    .Y(_065_));
 sky130_fd_sc_hd__inv_1 _422_ (.A(\dot.activations[31] ),
    .Y(_152_));
 sky130_fd_sc_hd__o211ai_1 _423_ (.A1(\dot.activations[30] ),
    .A2(_147_),
    .B1(net149),
    .C1(_152_),
    .Y(_153_));
 sky130_fd_sc_hd__o21ai_0 _424_ (.A1(_152_),
    .A2(net149),
    .B1(_153_),
    .Y(\dot.tree[11][8] ));
 sky130_fd_sc_hd__a21oi_1 _425_ (.A1(_145_),
    .A2(_149_),
    .B1(\dot.activations[31] ),
    .Y(_154_));
 sky130_fd_sc_hd__mux2_2 _426_ (.A0(\dot.activations[31] ),
    .A1(_154_),
    .S(net149),
    .X(\dot.tree[11][9] ));
 sky130_fd_sc_hd__o21ai_0 _427_ (.A1(_152_),
    .A2(net149),
    .B1(_153_),
    .Y(\dot.tree[11][10] ));
 sky130_fd_sc_hd__a21o_1 _428_ (.A1(_006_),
    .A2(_033_),
    .B1(_032_),
    .X(_155_));
 sky130_fd_sc_hd__a21oi_1 _429_ (.A1(_031_),
    .A2(_155_),
    .B1(_030_),
    .Y(_156_));
 sky130_fd_sc_hd__xnor2_1 _430_ (.A(_025_),
    .B(_156_),
    .Y(\dot.sum[5] ));
 sky130_fd_sc_hd__mux4_1 _431_ (.A0(\signs_q[2] ),
    .A1(\signs_q[10] ),
    .A2(\signs_q[18] ),
    .A3(\signs_q[26] ),
    .S0(net150),
    .S1(\row_q[1] ),
    .X(_157_));
 sky130_fd_sc_hd__xor2_1 _432_ (.A(\dot.activations[58] ),
    .B(_065_),
    .X(\dot.tree[15][2] ));
 sky130_fd_sc_hd__mux4_1 _433_ (.A0(\signs_q[34] ),
    .A1(\signs_q[42] ),
    .A2(\signs_q[50] ),
    .A3(\signs_q[58] ),
    .S0(net150),
    .S1(\row_q[1] ),
    .X(_158_));
 sky130_fd_sc_hd__mux2_2 _434_ (.A0(_157_),
    .A1(_158_),
    .S(\row_q[2] ),
    .X(_159_));
 sky130_fd_sc_hd__mux2_2 _436_ (.A0(_043_),
    .A1(\dot.activations[17] ),
    .S(_159_),
    .X(\dot.tree[10][1] ));
 sky130_fd_sc_hd__nor2_1 _437_ (.A(_042_),
    .B(_159_),
    .Y(_161_));
 sky130_fd_sc_hd__xor2_1 _438_ (.A(\dot.activations[18] ),
    .B(_161_),
    .X(\dot.tree[10][2] ));
 sky130_fd_sc_hd__nor3_1 _439_ (.A(\dot.activations[16] ),
    .B(\dot.activations[17] ),
    .C(\dot.activations[18] ),
    .Y(_162_));
 sky130_fd_sc_hd__nor2_1 _440_ (.A(_159_),
    .B(_162_),
    .Y(_163_));
 sky130_fd_sc_hd__xor2_1 _441_ (.A(\dot.activations[19] ),
    .B(_163_),
    .X(\dot.tree[10][3] ));
 sky130_fd_sc_hd__nor2_1 _442_ (.A(\dot.activations[18] ),
    .B(\dot.activations[19] ),
    .Y(_164_));
 sky130_fd_sc_hd__nor3_1 _443_ (.A(\dot.activations[57] ),
    .B(\dot.activations[58] ),
    .C(\dot.activations[56] ),
    .Y(_066_));
 sky130_fd_sc_hd__a21oi_1 _444_ (.A1(_042_),
    .A2(_164_),
    .B1(_159_),
    .Y(_165_));
 sky130_fd_sc_hd__xor2_1 _445_ (.A(\dot.activations[20] ),
    .B(_165_),
    .X(\dot.tree[10][4] ));
 sky130_fd_sc_hd__nor4b_1 _446_ (.A(\dot.activations[16] ),
    .B(\dot.activations[17] ),
    .C(\dot.activations[20] ),
    .D_N(_164_),
    .Y(_166_));
 sky130_fd_sc_hd__nor2_1 _447_ (.A(_159_),
    .B(_166_),
    .Y(_167_));
 sky130_fd_sc_hd__xor2_1 _448_ (.A(\dot.activations[21] ),
    .B(_167_),
    .X(\dot.tree[10][5] ));
 sky130_fd_sc_hd__nor2_1 _449_ (.A(\dot.activations[20] ),
    .B(\dot.activations[21] ),
    .Y(_168_));
 sky130_fd_sc_hd__nand3_1 _450_ (.A(_042_),
    .B(_164_),
    .C(_168_),
    .Y(_169_));
 sky130_fd_sc_hd__nand2b_1 _451_ (.A_N(_159_),
    .B(_169_),
    .Y(_170_));
 sky130_fd_sc_hd__xnor2_1 _452_ (.A(\dot.activations[22] ),
    .B(_170_),
    .Y(\dot.tree[10][6] ));
 sky130_fd_sc_hd__nor2_1 _453_ (.A(\dot.activations[21] ),
    .B(\dot.activations[22] ),
    .Y(_171_));
 sky130_fd_sc_hd__nor2_1 _454_ (.A(_063_),
    .B(_066_),
    .Y(_067_));
 sky130_fd_sc_hd__a21oi_1 _455_ (.A1(_166_),
    .A2(_171_),
    .B1(_159_),
    .Y(_172_));
 sky130_fd_sc_hd__xor2_1 _456_ (.A(\dot.activations[23] ),
    .B(_172_),
    .X(\dot.tree[10][7] ));
 sky130_fd_sc_hd__o21bai_1 _457_ (.A1(\dot.activations[22] ),
    .A2(_169_),
    .B1_N(\dot.activations[23] ),
    .Y(_173_));
 sky130_fd_sc_hd__nand2_1 _458_ (.A(\dot.activations[23] ),
    .B(_159_),
    .Y(_174_));
 sky130_fd_sc_hd__o21ai_0 _459_ (.A1(_159_),
    .A2(_173_),
    .B1(_174_),
    .Y(\dot.tree[10][8] ));
 sky130_fd_sc_hd__mux2_4 _460_ (.A0(_172_),
    .A1(_159_),
    .S(\dot.activations[23] ),
    .X(\dot.tree[10][9] ));
 sky130_fd_sc_hd__o21ai_0 _461_ (.A1(_159_),
    .A2(_173_),
    .B1(_174_),
    .Y(\dot.tree[10][10] ));
 sky130_fd_sc_hd__mux4_1 _462_ (.A0(\signs_q[1] ),
    .A1(\signs_q[9] ),
    .A2(\signs_q[17] ),
    .A3(\signs_q[25] ),
    .S0(\row_q[0] ),
    .S1(\row_q[1] ),
    .X(_175_));
 sky130_fd_sc_hd__mux4_1 _463_ (.A0(\signs_q[33] ),
    .A1(\signs_q[41] ),
    .A2(\signs_q[49] ),
    .A3(\signs_q[57] ),
    .S0(\row_q[0] ),
    .S1(\row_q[1] ),
    .X(_176_));
 sky130_fd_sc_hd__mux2_2 _464_ (.A0(_175_),
    .A1(_176_),
    .S(\row_q[2] ),
    .X(_177_));
 sky130_fd_sc_hd__xor2_1 _465_ (.A(\dot.activations[59] ),
    .B(_067_),
    .X(\dot.tree[15][3] ));
 sky130_fd_sc_hd__mux2_2 _467_ (.A0(_015_),
    .A1(\dot.activations[9] ),
    .S(_177_),
    .X(\dot.tree[9][1] ));
 sky130_fd_sc_hd__nor2_1 _468_ (.A(_014_),
    .B(_177_),
    .Y(_179_));
 sky130_fd_sc_hd__xor2_1 _469_ (.A(\dot.activations[10] ),
    .B(_179_),
    .X(\dot.tree[9][2] ));
 sky130_fd_sc_hd__nor3_1 _470_ (.A(\dot.activations[8] ),
    .B(\dot.activations[10] ),
    .C(\dot.activations[9] ),
    .Y(_180_));
 sky130_fd_sc_hd__nor2_1 _471_ (.A(_177_),
    .B(_180_),
    .Y(_181_));
 sky130_fd_sc_hd__xor2_1 _472_ (.A(\dot.activations[11] ),
    .B(_181_),
    .X(\dot.tree[9][3] ));
 sky130_fd_sc_hd__nor2_1 _473_ (.A(\dot.activations[10] ),
    .B(\dot.activations[11] ),
    .Y(_182_));
 sky130_fd_sc_hd__a21oi_1 _474_ (.A1(_014_),
    .A2(_182_),
    .B1(_177_),
    .Y(_183_));
 sky130_fd_sc_hd__xor2_1 _475_ (.A(\dot.activations[12] ),
    .B(_183_),
    .X(\dot.tree[9][4] ));
 sky130_fd_sc_hd__inv_1 _476_ (.A(\dot.activations[33] ),
    .Y(_044_));
 sky130_fd_sc_hd__nor2_1 _477_ (.A(\dot.activations[58] ),
    .B(\dot.activations[59] ),
    .Y(_068_));
 sky130_fd_sc_hd__nor4b_1 _478_ (.A(\dot.activations[8] ),
    .B(\dot.activations[9] ),
    .C(\dot.activations[12] ),
    .D_N(_182_),
    .Y(_184_));
 sky130_fd_sc_hd__nor2_1 _479_ (.A(_177_),
    .B(_184_),
    .Y(_185_));
 sky130_fd_sc_hd__xor2_1 _480_ (.A(\dot.activations[13] ),
    .B(_185_),
    .X(\dot.tree[9][5] ));
 sky130_fd_sc_hd__nor2_1 _481_ (.A(\dot.activations[13] ),
    .B(\dot.activations[12] ),
    .Y(_186_));
 sky130_fd_sc_hd__nand3_1 _482_ (.A(_014_),
    .B(_182_),
    .C(_186_),
    .Y(_187_));
 sky130_fd_sc_hd__nand2b_1 _483_ (.A_N(_177_),
    .B(_187_),
    .Y(_188_));
 sky130_fd_sc_hd__xnor2_1 _484_ (.A(\dot.activations[14] ),
    .B(_188_),
    .Y(\dot.tree[9][6] ));
 sky130_fd_sc_hd__nor2_1 _485_ (.A(\dot.activations[14] ),
    .B(\dot.activations[13] ),
    .Y(_189_));
 sky130_fd_sc_hd__a21oi_1 _486_ (.A1(_184_),
    .A2(_189_),
    .B1(_177_),
    .Y(_190_));
 sky130_fd_sc_hd__xor2_1 _487_ (.A(\dot.activations[15] ),
    .B(_190_),
    .X(\dot.tree[9][7] ));
 sky130_fd_sc_hd__a21oi_1 _488_ (.A1(_010_),
    .A2(_068_),
    .B1(_063_),
    .Y(_069_));
 sky130_fd_sc_hd__o21bai_1 _489_ (.A1(\dot.activations[14] ),
    .A2(_187_),
    .B1_N(\dot.activations[15] ),
    .Y(_191_));
 sky130_fd_sc_hd__nand2_1 _490_ (.A(\dot.activations[15] ),
    .B(_177_),
    .Y(_192_));
 sky130_fd_sc_hd__o21ai_0 _491_ (.A1(_177_),
    .A2(_191_),
    .B1(_192_),
    .Y(\dot.tree[9][8] ));
 sky130_fd_sc_hd__mux2_4 _492_ (.A0(_190_),
    .A1(_177_),
    .S(\dot.activations[15] ),
    .X(\dot.tree[9][9] ));
 sky130_fd_sc_hd__o21ai_0 _493_ (.A1(_177_),
    .A2(_191_),
    .B1(_192_),
    .Y(\dot.tree[9][10] ));
 sky130_fd_sc_hd__inv_1 _494_ (.A(\dot.activations[32] ),
    .Y(_045_));
 sky130_fd_sc_hd__mux4_2 _495_ (.A0(\signs_q[0] ),
    .A1(\signs_q[8] ),
    .A2(\signs_q[16] ),
    .A3(\signs_q[24] ),
    .S0(net150),
    .S1(\row_q[1] ),
    .X(_193_));
 sky130_fd_sc_hd__mux4_2 _496_ (.A0(\signs_q[32] ),
    .A1(\signs_q[40] ),
    .A2(\signs_q[48] ),
    .A3(\signs_q[56] ),
    .S0(net150),
    .S1(\row_q[1] ),
    .X(_194_));
 sky130_fd_sc_hd__mux2i_1 _497_ (.A0(_193_),
    .A1(_194_),
    .S(\row_q[2] ),
    .Y(_195_));
 sky130_fd_sc_hd__xor2_1 _499_ (.A(\dot.activations[60] ),
    .B(_069_),
    .X(\dot.tree[15][4] ));
 sky130_fd_sc_hd__nand2_1 _500_ (.A(_023_),
    .B(net148),
    .Y(_197_));
 sky130_fd_sc_hd__o21ai_0 _501_ (.A1(_021_),
    .A2(net148),
    .B1(_197_),
    .Y(\dot.tree[8][1] ));
 sky130_fd_sc_hd__nand2b_1 _502_ (.A_N(_022_),
    .B(net148),
    .Y(_198_));
 sky130_fd_sc_hd__xnor2_1 _503_ (.A(\dot.activations[2] ),
    .B(_198_),
    .Y(\dot.tree[8][2] ));
 sky130_fd_sc_hd__or3_1 _504_ (.A(\dot.activations[1] ),
    .B(\dot.activations[2] ),
    .C(\dot.activations[0] ),
    .X(_199_));
 sky130_fd_sc_hd__nand2_1 _505_ (.A(net148),
    .B(_199_),
    .Y(_200_));
 sky130_fd_sc_hd__xnor2_1 _506_ (.A(\dot.activations[3] ),
    .B(_200_),
    .Y(\dot.tree[8][3] ));
 sky130_fd_sc_hd__nand2b_1 _507_ (.A_N(\dot.activations[2] ),
    .B(_022_),
    .Y(_201_));
 sky130_fd_sc_hd__o21ai_0 _508_ (.A1(\dot.activations[3] ),
    .A2(_201_),
    .B1(net148),
    .Y(_202_));
 sky130_fd_sc_hd__xnor2_1 _509_ (.A(\dot.activations[4] ),
    .B(_202_),
    .Y(\dot.tree[8][4] ));
 sky130_fd_sc_hd__nor4b_1 _510_ (.A(\dot.activations[60] ),
    .B(\dot.activations[57] ),
    .C(\dot.activations[56] ),
    .D_N(_068_),
    .Y(_070_));
 sky130_fd_sc_hd__o31ai_1 _511_ (.A1(\dot.activations[3] ),
    .A2(\dot.activations[4] ),
    .A3(_199_),
    .B1(net148),
    .Y(_203_));
 sky130_fd_sc_hd__xnor2_1 _512_ (.A(\dot.activations[5] ),
    .B(_203_),
    .Y(\dot.tree[8][5] ));
 sky130_fd_sc_hd__or3_1 _513_ (.A(\dot.activations[3] ),
    .B(\dot.activations[4] ),
    .C(\dot.activations[5] ),
    .X(_204_));
 sky130_fd_sc_hd__o21ai_0 _514_ (.A1(_201_),
    .A2(_204_),
    .B1(net148),
    .Y(_205_));
 sky130_fd_sc_hd__xnor2_1 _515_ (.A(\dot.activations[6] ),
    .B(_205_),
    .Y(\dot.tree[8][6] ));
 sky130_fd_sc_hd__o31ai_1 _516_ (.A1(\dot.activations[6] ),
    .A2(_199_),
    .A3(_204_),
    .B1(net148),
    .Y(_206_));
 sky130_fd_sc_hd__xnor2_1 _517_ (.A(\dot.activations[7] ),
    .B(_206_),
    .Y(\dot.tree[8][7] ));
 sky130_fd_sc_hd__nor3_1 _518_ (.A(\dot.activations[6] ),
    .B(_201_),
    .C(_204_),
    .Y(_207_));
 sky130_fd_sc_hd__nor2_1 _519_ (.A(\dot.activations[7] ),
    .B(_207_),
    .Y(_208_));
 sky130_fd_sc_hd__mux2_2 _520_ (.A0(\dot.activations[7] ),
    .A1(_208_),
    .S(net148),
    .X(\dot.tree[8][8] ));
 sky130_fd_sc_hd__nor2_1 _521_ (.A(_063_),
    .B(_070_),
    .Y(_071_));
 sky130_fd_sc_hd__mux2i_1 _522_ (.A0(_206_),
    .A1(net148),
    .S(\dot.activations[7] ),
    .Y(\dot.tree[8][9] ));
 sky130_fd_sc_hd__mux2_2 _523_ (.A0(\dot.activations[7] ),
    .A1(_208_),
    .S(net148),
    .X(\dot.tree[8][10] ));
 sky130_fd_sc_hd__nor2b_1 _524_ (.A(_156_),
    .B_N(_025_),
    .Y(_209_));
 sky130_fd_sc_hd__o21a_1 _525_ (.A1(_027_),
    .A2(_026_),
    .B1(_055_),
    .X(_210_));
 sky130_fd_sc_hd__o31a_1 _526_ (.A1(_024_),
    .A2(_026_),
    .A3(_209_),
    .B1(_210_),
    .X(_211_));
 sky130_fd_sc_hd__o21a_1 _527_ (.A1(_054_),
    .A2(_211_),
    .B1(_029_),
    .X(_212_));
 sky130_fd_sc_hd__nor2_1 _528_ (.A(_028_),
    .B(_212_),
    .Y(_213_));
 sky130_fd_sc_hd__xnor2_1 _529_ (.A(_035_),
    .B(_213_),
    .Y(\dot.sum[9] ));
 sky130_fd_sc_hd__inv_1 _530_ (.A(\dot.activations[17] ),
    .Y(_041_));
 sky130_fd_sc_hd__inv_1 _531_ (.A(\dot.activations[57] ),
    .Y(_008_));
 sky130_fd_sc_hd__xor2_1 _532_ (.A(\dot.activations[61] ),
    .B(_071_),
    .X(\dot.tree[15][5] ));
 sky130_fd_sc_hd__inv_1 _533_ (.A(\dot.activations[40] ),
    .Y(_048_));
 sky130_fd_sc_hd__inv_1 _534_ (.A(\dot.activations[0] ),
    .Y(_020_));
 sky130_fd_sc_hd__inv_1 _535_ (.A(\dot.activations[48] ),
    .Y(_036_));
 sky130_fd_sc_hd__inv_1 _536_ (.A(\dot.activations[41] ),
    .Y(_049_));
 sky130_fd_sc_hd__inv_1 _537_ (.A(\dot.activations[56] ),
    .Y(_009_));
 sky130_fd_sc_hd__inv_1 _538_ (.A(\dot.activations[9] ),
    .Y(_012_));
 sky130_fd_sc_hd__xor2_1 _539_ (.A(_031_),
    .B(_007_),
    .X(\dot.sum[4] ));
 sky130_fd_sc_hd__a21oi_1 _540_ (.A1(_053_),
    .A2(_034_),
    .B1(_052_),
    .Y(_214_));
 sky130_fd_sc_hd__nor2_1 _541_ (.A(_054_),
    .B(_028_),
    .Y(_215_));
 sky130_fd_sc_hd__nand2_1 _542_ (.A(_214_),
    .B(_215_),
    .Y(_216_));
 sky130_fd_sc_hd__nor2_1 _543_ (.A(\dot.activations[60] ),
    .B(\dot.activations[61] ),
    .Y(_072_));
 sky130_fd_sc_hd__nand2_1 _544_ (.A(_035_),
    .B(_053_),
    .Y(_217_));
 sky130_fd_sc_hd__nor2_1 _545_ (.A(_029_),
    .B(_028_),
    .Y(_218_));
 sky130_fd_sc_hd__o21ai_0 _546_ (.A1(_217_),
    .A2(_218_),
    .B1(_214_),
    .Y(_219_));
 sky130_fd_sc_hd__o21ai_0 _547_ (.A1(_211_),
    .A2(_216_),
    .B1(_219_),
    .Y(_220_));
 sky130_fd_sc_hd__xnor2_1 _548_ (.A(\dot.tree[10][9] ),
    .B(\dot.tree[9][9] ),
    .Y(_221_));
 sky130_fd_sc_hd__xor2_1 _549_ (.A(\dot.tree[14][9] ),
    .B(\dot.tree[11][9] ),
    .X(_222_));
 sky130_fd_sc_hd__xor2_1 _550_ (.A(_002_),
    .B(_000_),
    .X(_223_));
 sky130_fd_sc_hd__xnor2_1 _551_ (.A(_001_),
    .B(_003_),
    .Y(_224_));
 sky130_fd_sc_hd__xnor2_1 _552_ (.A(_223_),
    .B(_224_),
    .Y(_225_));
 sky130_fd_sc_hd__xnor2_1 _553_ (.A(_004_),
    .B(_005_),
    .Y(_226_));
 sky130_fd_sc_hd__nand3_1 _554_ (.A(_010_),
    .B(_068_),
    .C(_072_),
    .Y(_073_));
 sky130_fd_sc_hd__xnor2_1 _555_ (.A(_225_),
    .B(_226_),
    .Y(_227_));
 sky130_fd_sc_hd__xnor2_1 _556_ (.A(\dot.tree[8][9] ),
    .B(_227_),
    .Y(_228_));
 sky130_fd_sc_hd__xnor3_1 _557_ (.A(_221_),
    .B(_222_),
    .C(_228_),
    .X(_229_));
 sky130_fd_sc_hd__xnor2_1 _558_ (.A(\dot.tree[13][9] ),
    .B(\dot.tree[12][9] ),
    .Y(_230_));
 sky130_fd_sc_hd__xnor2_1 _559_ (.A(\dot.tree[15][9] ),
    .B(_230_),
    .Y(_231_));
 sky130_fd_sc_hd__xor3_1 _560_ (.A(_220_),
    .B(_229_),
    .C(_231_),
    .X(\dot.sum[11] ));
 sky130_fd_sc_hd__o21ai_0 _561_ (.A1(_024_),
    .A2(_209_),
    .B1(_027_),
    .Y(_232_));
 sky130_fd_sc_hd__nor2_1 _562_ (.A(_055_),
    .B(_026_),
    .Y(_233_));
 sky130_fd_sc_hd__a21oi_1 _563_ (.A1(_232_),
    .A2(_233_),
    .B1(_211_),
    .Y(\dot.sum[7] ));
 sky130_fd_sc_hd__a21o_1 _564_ (.A1(_031_),
    .A2(_007_),
    .B1(_030_),
    .X(_234_));
 sky130_fd_sc_hd__nand2b_1 _565_ (.A_N(_063_),
    .B(_073_),
    .Y(_074_));
 sky130_fd_sc_hd__a21oi_1 _566_ (.A1(_025_),
    .A2(_234_),
    .B1(_024_),
    .Y(_235_));
 sky130_fd_sc_hd__xnor2_1 _567_ (.A(_027_),
    .B(_235_),
    .Y(\dot.sum[6] ));
 sky130_fd_sc_hd__inv_1 _568_ (.A(_027_),
    .Y(_236_));
 sky130_fd_sc_hd__o21bai_1 _569_ (.A1(_236_),
    .A2(_235_),
    .B1_N(_026_),
    .Y(_237_));
 sky130_fd_sc_hd__a21oi_1 _570_ (.A1(_055_),
    .A2(_237_),
    .B1(_054_),
    .Y(_238_));
 sky130_fd_sc_hd__xnor2_1 _571_ (.A(_029_),
    .B(_238_),
    .Y(\dot.sum[8] ));
 sky130_fd_sc_hd__inv_1 _572_ (.A(_029_),
    .Y(_239_));
 sky130_fd_sc_hd__o21bai_1 _573_ (.A1(_239_),
    .A2(_238_),
    .B1_N(_028_),
    .Y(_240_));
 sky130_fd_sc_hd__a21oi_1 _574_ (.A1(_035_),
    .A2(_240_),
    .B1(_034_),
    .Y(_241_));
 sky130_fd_sc_hd__xnor2_1 _575_ (.A(_053_),
    .B(_241_),
    .Y(\dot.sum[10] ));
 sky130_fd_sc_hd__xnor2_1 _576_ (.A(\dot.activations[62] ),
    .B(_074_),
    .Y(\dot.tree[15][6] ));
 sky130_fd_sc_hd__inv_1 _577_ (.A(\dot.activations[16] ),
    .Y(_040_));
 sky130_fd_sc_hd__nor2_1 _578_ (.A(\dot.activations[61] ),
    .B(\dot.activations[62] ),
    .Y(_075_));
 sky130_fd_sc_hd__a21oi_1 _579_ (.A1(_070_),
    .A2(_075_),
    .B1(_063_),
    .Y(_076_));
 sky130_fd_sc_hd__xor2_1 _580_ (.A(\dot.activations[63] ),
    .B(_076_),
    .X(\dot.tree[15][7] ));
 sky130_fd_sc_hd__o21bai_1 _581_ (.A1(\dot.activations[62] ),
    .A2(_073_),
    .B1_N(\dot.activations[63] ),
    .Y(_077_));
 sky130_fd_sc_hd__nand2_1 _582_ (.A(\dot.activations[63] ),
    .B(_063_),
    .Y(_078_));
 sky130_fd_sc_hd__o21ai_0 _583_ (.A1(_063_),
    .A2(_077_),
    .B1(_078_),
    .Y(\dot.tree[15][8] ));
 sky130_fd_sc_hd__mux2_2 _584_ (.A0(_076_),
    .A1(_063_),
    .S(\dot.activations[63] ),
    .X(\dot.tree[15][9] ));
 sky130_fd_sc_hd__o21ai_0 _585_ (.A1(_063_),
    .A2(_077_),
    .B1(_078_),
    .Y(\dot.tree[15][10] ));
 sky130_fd_sc_hd__inv_1 _586_ (.A(\dot.activations[49] ),
    .Y(_037_));
 sky130_fd_sc_hd__mux4_1 _587_ (.A0(\signs_q[6] ),
    .A1(\signs_q[14] ),
    .A2(\signs_q[22] ),
    .A3(\signs_q[30] ),
    .S0(\row_q[0] ),
    .S1(\row_q[1] ),
    .X(_079_));
 sky130_fd_sc_hd__inv_1 _588_ (.A(\dot.activations[1] ),
    .Y(_021_));
 sky130_fd_sc_hd__mux4_1 _589_ (.A0(\signs_q[38] ),
    .A1(\signs_q[46] ),
    .A2(\signs_q[54] ),
    .A3(\signs_q[62] ),
    .S0(\row_q[0] ),
    .S1(\row_q[1] ),
    .X(_080_));
 sky130_fd_sc_hd__mux2i_1 _590_ (.A0(_079_),
    .A1(_080_),
    .S(\row_q[2] ),
    .Y(_081_));
 sky130_fd_sc_hd__nand2_1 _592_ (.A(_039_),
    .B(net147),
    .Y(_083_));
 sky130_fd_sc_hd__o21ai_0 _593_ (.A1(_037_),
    .A2(net147),
    .B1(_083_),
    .Y(\dot.tree[14][1] ));
 sky130_fd_sc_hd__nand2b_1 _594_ (.A_N(_038_),
    .B(net147),
    .Y(_084_));
 sky130_fd_sc_hd__xnor2_1 _595_ (.A(\dot.activations[50] ),
    .B(_084_),
    .Y(\dot.tree[14][2] ));
 sky130_fd_sc_hd__o31ai_1 _596_ (.A1(\dot.activations[49] ),
    .A2(\dot.activations[50] ),
    .A3(\dot.activations[48] ),
    .B1(net147),
    .Y(_085_));
 sky130_fd_sc_hd__xnor2_1 _597_ (.A(\dot.activations[51] ),
    .B(_085_),
    .Y(\dot.tree[14][3] ));
 sky130_fd_sc_hd__nor2_1 _598_ (.A(\dot.activations[50] ),
    .B(\dot.activations[51] ),
    .Y(_086_));
 sky130_fd_sc_hd__nand2_1 _600_ (.A(_038_),
    .B(_086_),
    .Y(_087_));
 sky130_fd_sc_hd__nand2_1 _601_ (.A(net147),
    .B(_087_),
    .Y(_088_));
 sky130_fd_sc_hd__xnor2_1 _602_ (.A(\dot.activations[52] ),
    .B(_088_),
    .Y(\dot.tree[14][4] ));
 sky130_fd_sc_hd__nor4b_1 _603_ (.A(\dot.activations[49] ),
    .B(\dot.activations[52] ),
    .C(\dot.activations[48] ),
    .D_N(_086_),
    .Y(_089_));
 sky130_fd_sc_hd__nand2b_1 _604_ (.A_N(_089_),
    .B(net147),
    .Y(_090_));
 sky130_fd_sc_hd__xnor2_1 _605_ (.A(\dot.activations[53] ),
    .B(_090_),
    .Y(\dot.tree[14][5] ));
 sky130_fd_sc_hd__or3_1 _606_ (.A(\dot.activations[52] ),
    .B(\dot.activations[53] ),
    .C(_087_),
    .X(_091_));
 sky130_fd_sc_hd__nand2_1 _607_ (.A(net147),
    .B(_091_),
    .Y(_092_));
 sky130_fd_sc_hd__xnor2_1 _608_ (.A(\dot.activations[54] ),
    .B(_092_),
    .Y(\dot.tree[14][6] ));
 sky130_fd_sc_hd__nor2_1 _609_ (.A(\dot.activations[53] ),
    .B(\dot.activations[54] ),
    .Y(_093_));
 sky130_fd_sc_hd__nand2_1 _611_ (.A(_089_),
    .B(_093_),
    .Y(_094_));
 sky130_fd_sc_hd__nand2_1 _612_ (.A(net147),
    .B(_094_),
    .Y(_095_));
 sky130_fd_sc_hd__xnor2_1 _613_ (.A(\dot.activations[55] ),
    .B(_095_),
    .Y(\dot.tree[14][7] ));
 sky130_fd_sc_hd__inv_1 _614_ (.A(\dot.activations[55] ),
    .Y(_096_));
 sky130_fd_sc_hd__o211ai_1 _615_ (.A1(\dot.activations[54] ),
    .A2(_091_),
    .B1(net147),
    .C1(_096_),
    .Y(_097_));
 sky130_fd_sc_hd__o21ai_0 _616_ (.A1(_096_),
    .A2(net147),
    .B1(_097_),
    .Y(\dot.tree[14][8] ));
 sky130_fd_sc_hd__a21oi_1 _617_ (.A1(_089_),
    .A2(_093_),
    .B1(\dot.activations[55] ),
    .Y(_098_));
 sky130_fd_sc_hd__mux2_2 _618_ (.A0(\dot.activations[55] ),
    .A1(_098_),
    .S(net147),
    .X(\dot.tree[14][9] ));
 sky130_fd_sc_hd__o21ai_0 _619_ (.A1(_096_),
    .A2(net147),
    .B1(_097_),
    .Y(\dot.tree[14][10] ));
 sky130_fd_sc_hd__mux4_2 _620_ (.A0(\signs_q[5] ),
    .A1(\signs_q[13] ),
    .A2(\signs_q[21] ),
    .A3(\signs_q[29] ),
    .S0(net150),
    .S1(\row_q[1] ),
    .X(_099_));
 sky130_fd_sc_hd__mux4_2 _622_ (.A0(\signs_q[37] ),
    .A1(\signs_q[45] ),
    .A2(\signs_q[53] ),
    .A3(\signs_q[61] ),
    .S0(net150),
    .S1(\row_q[1] ),
    .X(_100_));
 sky130_fd_sc_hd__mux2_2 _623_ (.A0(_099_),
    .A1(_100_),
    .S(\row_q[2] ),
    .X(_101_));
 sky130_fd_sc_hd__mux2_2 _625_ (.A0(_051_),
    .A1(\dot.activations[41] ),
    .S(_101_),
    .X(\dot.tree[13][1] ));
 sky130_fd_sc_hd__nor2_1 _626_ (.A(_050_),
    .B(_101_),
    .Y(_103_));
 sky130_fd_sc_hd__xor2_1 _627_ (.A(\dot.activations[42] ),
    .B(_103_),
    .X(\dot.tree[13][2] ));
 sky130_fd_sc_hd__nor3_1 _628_ (.A(\dot.activations[41] ),
    .B(\dot.activations[42] ),
    .C(\dot.activations[40] ),
    .Y(_104_));
 sky130_fd_sc_hd__nor2_1 _629_ (.A(_101_),
    .B(_104_),
    .Y(_105_));
 sky130_fd_sc_hd__xor2_1 _630_ (.A(\dot.activations[43] ),
    .B(_105_),
    .X(\dot.tree[13][3] ));
 sky130_fd_sc_hd__nor2_1 _631_ (.A(\dot.activations[42] ),
    .B(\dot.activations[43] ),
    .Y(_106_));
 sky130_fd_sc_hd__a21oi_1 _633_ (.A1(_050_),
    .A2(_106_),
    .B1(_101_),
    .Y(_107_));
 sky130_fd_sc_hd__xor2_1 _634_ (.A(\dot.activations[44] ),
    .B(_107_),
    .X(\dot.tree[13][4] ));
 sky130_fd_sc_hd__nor4b_1 _635_ (.A(\dot.activations[41] ),
    .B(\dot.activations[44] ),
    .C(\dot.activations[40] ),
    .D_N(_106_),
    .Y(_108_));
 sky130_fd_sc_hd__nor2_1 _636_ (.A(_101_),
    .B(_108_),
    .Y(_109_));
 sky130_fd_sc_hd__xor2_1 _637_ (.A(\dot.activations[45] ),
    .B(_109_),
    .X(\dot.tree[13][5] ));
 sky130_fd_sc_hd__nor2_1 _638_ (.A(\dot.activations[44] ),
    .B(\dot.activations[45] ),
    .Y(_110_));
 sky130_fd_sc_hd__nand3_1 _639_ (.A(_050_),
    .B(_106_),
    .C(_110_),
    .Y(_111_));
 sky130_fd_sc_hd__nand2b_1 _640_ (.A_N(_101_),
    .B(_111_),
    .Y(_112_));
 sky130_fd_sc_hd__xnor2_1 _641_ (.A(\dot.activations[46] ),
    .B(_112_),
    .Y(\dot.tree[13][6] ));
 sky130_fd_sc_hd__nor2_1 _642_ (.A(\dot.activations[45] ),
    .B(\dot.activations[46] ),
    .Y(_113_));
 sky130_fd_sc_hd__mux4_2 _643_ (.A0(\signs_q[7] ),
    .A1(\signs_q[15] ),
    .A2(\signs_q[23] ),
    .A3(\signs_q[31] ),
    .S0(net150),
    .S1(\row_q[1] ),
    .X(_060_));
 sky130_fd_sc_hd__a21oi_1 _644_ (.A1(_108_),
    .A2(_113_),
    .B1(_101_),
    .Y(_114_));
 sky130_fd_sc_hd__xor2_1 _645_ (.A(\dot.activations[47] ),
    .B(_114_),
    .X(\dot.tree[13][7] ));
 sky130_fd_sc_hd__o21bai_1 _646_ (.A1(\dot.activations[46] ),
    .A2(_111_),
    .B1_N(\dot.activations[47] ),
    .Y(_115_));
 sky130_fd_sc_hd__nand2_1 _647_ (.A(\dot.activations[47] ),
    .B(_101_),
    .Y(_116_));
 sky130_fd_sc_hd__o21ai_0 _648_ (.A1(_101_),
    .A2(_115_),
    .B1(_116_),
    .Y(\dot.tree[13][8] ));
 sky130_fd_sc_hd__mux2_2 _649_ (.A0(_114_),
    .A1(_101_),
    .S(\dot.activations[47] ),
    .X(\dot.tree[13][9] ));
 sky130_fd_sc_hd__o21ai_0 _650_ (.A1(_101_),
    .A2(_115_),
    .B1(_116_),
    .Y(\dot.tree[13][10] ));
 sky130_fd_sc_hd__mux4_2 _651_ (.A0(\signs_q[4] ),
    .A1(\signs_q[12] ),
    .A2(\signs_q[20] ),
    .A3(\signs_q[28] ),
    .S0(net150),
    .S1(\row_q[1] ),
    .X(_117_));
 sky130_fd_sc_hd__mux4_2 _652_ (.A0(\signs_q[36] ),
    .A1(\signs_q[44] ),
    .A2(\signs_q[52] ),
    .A3(\signs_q[60] ),
    .S0(net150),
    .S1(\row_q[1] ),
    .X(_118_));
 sky130_fd_sc_hd__mux2_2 _653_ (.A0(_117_),
    .A1(_118_),
    .S(\row_q[2] ),
    .X(_119_));
 sky130_fd_sc_hd__fa_1 _654_ (.A(\dot.tree[9][9] ),
    .B(\dot.tree[8][9] ),
    .CIN(_242_),
    .COUT(_243_),
    .SUM(_244_));
 sky130_fd_sc_hd__fa_1 _655_ (.A(_245_),
    .B(_246_),
    .CIN(_247_),
    .COUT(_248_),
    .SUM(_249_));
 sky130_fd_sc_hd__fa_1 _656_ (.A(_250_),
    .B(_251_),
    .CIN(_252_),
    .COUT(_000_),
    .SUM(_253_));
 sky130_fd_sc_hd__fa_1 _657_ (.A(_254_),
    .B(_255_),
    .CIN(_256_),
    .COUT(_251_),
    .SUM(_257_));
 sky130_fd_sc_hd__fa_1 _658_ (.A(\dot.tree[15][7] ),
    .B(\dot.tree[14][7] ),
    .CIN(\dot.tree[13][7] ),
    .COUT(_258_),
    .SUM(_259_));
 sky130_fd_sc_hd__fa_1 _659_ (.A(\dot.tree[9][10] ),
    .B(\dot.tree[8][10] ),
    .CIN(_260_),
    .COUT(_001_),
    .SUM(_252_));
 sky130_fd_sc_hd__fa_1 _660_ (.A(_261_),
    .B(_262_),
    .CIN(_263_),
    .COUT(_264_),
    .SUM(_265_));
 sky130_fd_sc_hd__fa_1 _661_ (.A(\dot.tree[15][5] ),
    .B(\dot.tree[14][5] ),
    .CIN(\dot.tree[13][5] ),
    .COUT(_266_),
    .SUM(_245_));
 sky130_fd_sc_hd__fa_1 _662_ (.A(\dot.tree[12][3] ),
    .B(\dot.tree[11][3] ),
    .CIN(\dot.tree[10][3] ),
    .COUT(_267_),
    .SUM(_268_));
 sky130_fd_sc_hd__fa_1 _663_ (.A(\dot.tree[15][4] ),
    .B(\dot.tree[14][4] ),
    .CIN(\dot.tree[13][4] ),
    .COUT(_246_),
    .SUM(_261_));
 sky130_fd_sc_hd__fa_1 _664_ (.A(\dot.tree[15][3] ),
    .B(\dot.tree[14][3] ),
    .CIN(\dot.tree[13][3] ),
    .COUT(_262_),
    .SUM(_269_));
 sky130_fd_sc_hd__fa_1 _665_ (.A(\dot.tree[12][7] ),
    .B(\dot.tree[11][7] ),
    .CIN(\dot.tree[10][7] ),
    .COUT(_270_),
    .SUM(_271_));
 sky130_fd_sc_hd__fa_1 _666_ (.A(\dot.tree[12][6] ),
    .B(\dot.tree[11][6] ),
    .CIN(\dot.tree[10][6] ),
    .COUT(_272_),
    .SUM(_273_));
 sky130_fd_sc_hd__fa_1 _667_ (.A(\dot.tree[15][8] ),
    .B(\dot.tree[14][8] ),
    .CIN(\dot.tree[13][8] ),
    .COUT(_255_),
    .SUM(_274_));
 sky130_fd_sc_hd__fa_1 _668_ (.A(\dot.tree[15][2] ),
    .B(\dot.tree[14][2] ),
    .CIN(\dot.tree[13][2] ),
    .COUT(_275_),
    .SUM(_276_));
 sky130_fd_sc_hd__fa_1 _669_ (.A(\dot.activations[16] ),
    .B(\dot.activations[24] ),
    .CIN(\dot.activations[32] ),
    .COUT(_277_),
    .SUM(_278_));
 sky130_fd_sc_hd__fa_1 _670_ (.A(\dot.tree[12][5] ),
    .B(\dot.tree[11][5] ),
    .CIN(\dot.tree[10][5] ),
    .COUT(_279_),
    .SUM(_247_));
 sky130_fd_sc_hd__fa_1 _671_ (.A(_280_),
    .B(_281_),
    .CIN(_282_),
    .COUT(_002_),
    .SUM(_250_));
 sky130_fd_sc_hd__fa_1 _672_ (.A(\dot.tree[15][9] ),
    .B(\dot.tree[14][9] ),
    .CIN(\dot.tree[13][9] ),
    .COUT(_281_),
    .SUM(_254_));
 sky130_fd_sc_hd__fa_1 _673_ (.A(\dot.tree[15][1] ),
    .B(\dot.tree[14][1] ),
    .CIN(\dot.tree[13][1] ),
    .COUT(_283_),
    .SUM(_284_));
 sky130_fd_sc_hd__fa_1 _674_ (.A(\dot.activations[40] ),
    .B(\dot.activations[48] ),
    .CIN(\dot.activations[56] ),
    .COUT(_285_),
    .SUM(_286_));
 sky130_fd_sc_hd__fa_1 _675_ (.A(\dot.tree[12][4] ),
    .B(\dot.tree[11][4] ),
    .CIN(\dot.tree[10][4] ),
    .COUT(_287_),
    .SUM(_263_));
 sky130_fd_sc_hd__fa_1 _676_ (.A(\dot.tree[9][8] ),
    .B(\dot.tree[8][8] ),
    .CIN(_270_),
    .COUT(_288_),
    .SUM(_289_));
 sky130_fd_sc_hd__fa_1 _677_ (.A(_290_),
    .B(_291_),
    .CIN(_292_),
    .COUT(_293_),
    .SUM(_294_));
 sky130_fd_sc_hd__fa_1 _678_ (.A(_284_),
    .B(_285_),
    .CIN(_295_),
    .COUT(_291_),
    .SUM(_296_));
 sky130_fd_sc_hd__fa_1 _679_ (.A(\dot.tree[12][2] ),
    .B(\dot.tree[11][2] ),
    .CIN(\dot.tree[10][2] ),
    .COUT(_297_),
    .SUM(_298_));
 sky130_fd_sc_hd__fa_1 _680_ (.A(_299_),
    .B(_300_),
    .CIN(_301_),
    .COUT(_302_),
    .SUM(_303_));
 sky130_fd_sc_hd__fa_1 _681_ (.A(_304_),
    .B(_305_),
    .CIN(_306_),
    .COUT(_307_),
    .SUM(_308_));
 sky130_fd_sc_hd__fa_1 _682_ (.A(\dot.tree[9][5] ),
    .B(\dot.tree[8][5] ),
    .CIN(_287_),
    .COUT(_309_),
    .SUM(_310_));
 sky130_fd_sc_hd__fa_1 _683_ (.A(_243_),
    .B(_253_),
    .CIN(_311_),
    .COUT(_003_),
    .SUM(_312_));
 sky130_fd_sc_hd__fa_1 _684_ (.A(\dot.tree[12][1] ),
    .B(\dot.tree[11][1] ),
    .CIN(\dot.tree[10][1] ),
    .COUT(_313_),
    .SUM(_295_));
 sky130_fd_sc_hd__fa_1 _685_ (.A(_257_),
    .B(_314_),
    .CIN(_244_),
    .COUT(_311_),
    .SUM(_315_));
 sky130_fd_sc_hd__fa_1 _686_ (.A(_316_),
    .B(_317_),
    .CIN(_289_),
    .COUT(_318_),
    .SUM(_305_));
 sky130_fd_sc_hd__fa_1 _687_ (.A(_319_),
    .B(_320_),
    .CIN(_293_),
    .COUT(_321_),
    .SUM(_322_));
 sky130_fd_sc_hd__fa_1 _688_ (.A(_323_),
    .B(_294_),
    .CIN(_324_),
    .COUT(_325_),
    .SUM(_326_));
 sky130_fd_sc_hd__fa_1 _689_ (.A(_327_),
    .B(_328_),
    .CIN(_329_),
    .COUT(_306_),
    .SUM(_330_));
 sky130_fd_sc_hd__fa_1 _690_ (.A(_331_),
    .B(_330_),
    .CIN(_332_),
    .COUT(_333_),
    .SUM(_334_));
 sky130_fd_sc_hd__fa_1 _691_ (.A(_335_),
    .B(_336_),
    .CIN(_337_),
    .COUT(_338_),
    .SUM(\dot.sum[1] ));
 sky130_fd_sc_hd__fa_1 _692_ (.A(_339_),
    .B(_248_),
    .CIN(_340_),
    .COUT(_332_),
    .SUM(_341_));
 sky130_fd_sc_hd__fa_1 _693_ (.A(_249_),
    .B(_264_),
    .CIN(_310_),
    .COUT(_342_),
    .SUM(_300_));
 sky130_fd_sc_hd__fa_1 _694_ (.A(_343_),
    .B(_266_),
    .CIN(_273_),
    .COUT(_328_),
    .SUM(_339_));
 sky130_fd_sc_hd__fa_1 _695_ (.A(\dot.tree[9][7] ),
    .B(\dot.tree[8][7] ),
    .CIN(_272_),
    .COUT(_304_),
    .SUM(_329_));
 sky130_fd_sc_hd__fa_1 _696_ (.A(\dot.tree[9][2] ),
    .B(\dot.tree[8][2] ),
    .CIN(_313_),
    .COUT(_319_),
    .SUM(_292_));
 sky130_fd_sc_hd__fa_1 _697_ (.A(_309_),
    .B(_341_),
    .CIN(_342_),
    .COUT(_344_),
    .SUM(_345_));
 sky130_fd_sc_hd__fa_1 _698_ (.A(\dot.tree[15][6] ),
    .B(\dot.tree[14][6] ),
    .CIN(\dot.tree[13][6] ),
    .COUT(_346_),
    .SUM(_343_));
 sky130_fd_sc_hd__fa_1 _699_ (.A(\dot.tree[15][10] ),
    .B(\dot.tree[14][10] ),
    .CIN(\dot.tree[13][10] ),
    .COUT(_004_),
    .SUM(_280_));
 sky130_fd_sc_hd__fa_1 _700_ (.A(\dot.tree[12][8] ),
    .B(\dot.tree[11][8] ),
    .CIN(\dot.tree[10][8] ),
    .COUT(_242_),
    .SUM(_347_));
 sky130_fd_sc_hd__fa_1 _701_ (.A(\dot.tree[12][10] ),
    .B(\dot.tree[11][10] ),
    .CIN(\dot.tree[10][10] ),
    .COUT(_005_),
    .SUM(_282_));
 sky130_fd_sc_hd__fa_1 _702_ (.A(\dot.tree[12][9] ),
    .B(\dot.tree[11][9] ),
    .CIN(\dot.tree[10][9] ),
    .COUT(_260_),
    .SUM(_256_));
 sky130_fd_sc_hd__fa_1 _703_ (.A(_348_),
    .B(_349_),
    .CIN(_350_),
    .COUT(_351_),
    .SUM(_352_));
 sky130_fd_sc_hd__fa_1 _704_ (.A(\dot.tree[9][1] ),
    .B(\dot.tree[8][1] ),
    .CIN(_277_),
    .COUT(_323_),
    .SUM(_353_));
 sky130_fd_sc_hd__fa_1 _705_ (.A(_296_),
    .B(_354_),
    .CIN(_353_),
    .COUT(_324_),
    .SUM(_336_));
 sky130_fd_sc_hd__fa_1 _706_ (.A(_265_),
    .B(_355_),
    .CIN(_356_),
    .COUT(_301_),
    .SUM(_349_));
 sky130_fd_sc_hd__fa_1 _707_ (.A(_276_),
    .B(_283_),
    .CIN(_298_),
    .COUT(_357_),
    .SUM(_290_));
 sky130_fd_sc_hd__fa_1 _708_ (.A(_358_),
    .B(_357_),
    .CIN(_359_),
    .COUT(_350_),
    .SUM(_320_));
 sky130_fd_sc_hd__fa_1 _709_ (.A(_269_),
    .B(_275_),
    .CIN(_268_),
    .COUT(_355_),
    .SUM(_358_));
 sky130_fd_sc_hd__fa_1 _710_ (.A(\dot.tree[9][6] ),
    .B(\dot.tree[8][6] ),
    .CIN(_279_),
    .COUT(_331_),
    .SUM(_340_));
 sky130_fd_sc_hd__fa_1 _711_ (.A(_274_),
    .B(_258_),
    .CIN(_347_),
    .COUT(_314_),
    .SUM(_316_));
 sky130_fd_sc_hd__fa_1 _712_ (.A(_259_),
    .B(_346_),
    .CIN(_271_),
    .COUT(_317_),
    .SUM(_327_));
 sky130_fd_sc_hd__fa_1 _713_ (.A(\dot.tree[9][3] ),
    .B(\dot.tree[8][3] ),
    .CIN(_297_),
    .COUT(_348_),
    .SUM(_359_));
 sky130_fd_sc_hd__fa_1 _714_ (.A(\dot.tree[9][4] ),
    .B(\dot.tree[8][4] ),
    .CIN(_267_),
    .COUT(_299_),
    .SUM(_356_));
 sky130_fd_sc_hd__fa_1 _715_ (.A(_288_),
    .B(_315_),
    .CIN(_318_),
    .COUT(_360_),
    .SUM(_361_));
 sky130_fd_sc_hd__fa_1 _716_ (.A(_322_),
    .B(_325_),
    .CIN(_006_),
    .COUT(_007_),
    .SUM(\dot.sum[3] ));
 sky130_fd_sc_hd__ha_1 _717_ (.A(_008_),
    .B(_009_),
    .COUT(_010_),
    .SUM(_011_));
 sky130_fd_sc_hd__ha_1 _718_ (.A(\dot.activations[0] ),
    .B(\dot.activations[8] ),
    .COUT(_335_),
    .SUM(_362_));
 sky130_fd_sc_hd__ha_1 _719_ (.A(_326_),
    .B(_338_),
    .COUT(_006_),
    .SUM(\dot.sum[2] ));
 sky130_fd_sc_hd__ha_1 _720_ (.A(_012_),
    .B(_013_),
    .COUT(_014_),
    .SUM(_015_));
 sky130_fd_sc_hd__ha_1 _721_ (.A(_016_),
    .B(_017_),
    .COUT(_018_),
    .SUM(_019_));
 sky130_fd_sc_hd__ha_1 _722_ (.A(_020_),
    .B(_021_),
    .COUT(_022_),
    .SUM(_023_));
 sky130_fd_sc_hd__ha_1 _723_ (.A(_303_),
    .B(_351_),
    .COUT(_024_),
    .SUM(_025_));
 sky130_fd_sc_hd__ha_1 _724_ (.A(_345_),
    .B(_302_),
    .COUT(_026_),
    .SUM(_027_));
 sky130_fd_sc_hd__ha_1 _725_ (.A(_308_),
    .B(_333_),
    .COUT(_028_),
    .SUM(_029_));
 sky130_fd_sc_hd__ha_1 _726_ (.A(_352_),
    .B(_321_),
    .COUT(_030_),
    .SUM(_031_));
 sky130_fd_sc_hd__ha_1 _727_ (.A(_322_),
    .B(_325_),
    .COUT(_032_),
    .SUM(_033_));
 sky130_fd_sc_hd__ha_1 _728_ (.A(_361_),
    .B(_307_),
    .COUT(_034_),
    .SUM(_035_));
 sky130_fd_sc_hd__ha_1 _729_ (.A(_036_),
    .B(_037_),
    .COUT(_038_),
    .SUM(_039_));
 sky130_fd_sc_hd__ha_1 _730_ (.A(_286_),
    .B(_278_),
    .COUT(_354_),
    .SUM(_363_));
 sky130_fd_sc_hd__ha_1 _731_ (.A(_040_),
    .B(_041_),
    .COUT(_042_),
    .SUM(_043_));
 sky130_fd_sc_hd__ha_1 _732_ (.A(_044_),
    .B(_045_),
    .COUT(_046_),
    .SUM(_047_));
 sky130_fd_sc_hd__ha_1 _733_ (.A(_363_),
    .B(_362_),
    .COUT(_337_),
    .SUM(\dot.sum[0] ));
 sky130_fd_sc_hd__ha_1 _734_ (.A(_048_),
    .B(_049_),
    .COUT(_050_),
    .SUM(_051_));
 sky130_fd_sc_hd__ha_1 _735_ (.A(_312_),
    .B(_360_),
    .COUT(_052_),
    .SUM(_053_));
 sky130_fd_sc_hd__ha_1 _736_ (.A(_334_),
    .B(_344_),
    .COUT(_054_),
    .SUM(_055_));
 sky130_fd_sc_hd__clkbuf_16 clkbuf_0_clk (.A(clk),
    .X(clknet_0_clk));
 sky130_fd_sc_hd__clkbuf_16 clkbuf_4_0_0_clk (.A(clknet_0_clk),
    .X(clknet_4_0_0_clk));
 sky130_fd_sc_hd__clkbuf_16 clkbuf_4_10_0_clk (.A(clknet_0_clk),
    .X(clknet_4_10_0_clk));
 sky130_fd_sc_hd__clkbuf_16 clkbuf_4_11_0_clk (.A(clknet_0_clk),
    .X(clknet_4_11_0_clk));
 sky130_fd_sc_hd__clkbuf_16 clkbuf_4_12_0_clk (.A(clknet_0_clk),
    .X(clknet_4_12_0_clk));
 sky130_fd_sc_hd__clkbuf_16 clkbuf_4_13_0_clk (.A(clknet_0_clk),
    .X(clknet_4_13_0_clk));
 sky130_fd_sc_hd__clkbuf_16 clkbuf_4_14_0_clk (.A(clknet_0_clk),
    .X(clknet_4_14_0_clk));
 sky130_fd_sc_hd__clkbuf_16 clkbuf_4_15_0_clk (.A(clknet_0_clk),
    .X(clknet_4_15_0_clk));
 sky130_fd_sc_hd__clkbuf_16 clkbuf_4_1_0_clk (.A(clknet_0_clk),
    .X(clknet_4_1_0_clk));
 sky130_fd_sc_hd__clkbuf_16 clkbuf_4_2_0_clk (.A(clknet_0_clk),
    .X(clknet_4_2_0_clk));
 sky130_fd_sc_hd__clkbuf_16 clkbuf_4_3_0_clk (.A(clknet_0_clk),
    .X(clknet_4_3_0_clk));
 sky130_fd_sc_hd__clkbuf_16 clkbuf_4_4_0_clk (.A(clknet_0_clk),
    .X(clknet_4_4_0_clk));
 sky130_fd_sc_hd__clkbuf_16 clkbuf_4_5_0_clk (.A(clknet_0_clk),
    .X(clknet_4_5_0_clk));
 sky130_fd_sc_hd__clkbuf_16 clkbuf_4_6_0_clk (.A(clknet_0_clk),
    .X(clknet_4_6_0_clk));
 sky130_fd_sc_hd__clkbuf_16 clkbuf_4_7_0_clk (.A(clknet_0_clk),
    .X(clknet_4_7_0_clk));
 sky130_fd_sc_hd__clkbuf_16 clkbuf_4_8_0_clk (.A(clknet_0_clk),
    .X(clknet_4_8_0_clk));
 sky130_fd_sc_hd__clkbuf_16 clkbuf_4_9_0_clk (.A(clknet_0_clk),
    .X(clknet_4_9_0_clk));
 sky130_fd_sc_hd__clkinvlp_4 clkload0 (.A(clknet_4_0_0_clk));
 sky130_fd_sc_hd__inv_6 clkload1 (.A(clknet_4_1_0_clk));
 sky130_fd_sc_hd__clkinv_8 clkload10 (.A(clknet_4_11_0_clk));
 sky130_fd_sc_hd__clkinv_8 clkload11 (.A(clknet_4_12_0_clk));
 sky130_fd_sc_hd__clkinv_8 clkload12 (.A(clknet_4_13_0_clk));
 sky130_fd_sc_hd__inv_8 clkload13 (.A(clknet_4_14_0_clk));
 sky130_fd_sc_hd__inv_8 clkload14 (.A(clknet_4_15_0_clk));
 sky130_fd_sc_hd__inv_8 clkload2 (.A(clknet_4_2_0_clk));
 sky130_fd_sc_hd__clkinv_8 clkload3 (.A(clknet_4_3_0_clk));
 sky130_fd_sc_hd__clkinv_4 clkload4 (.A(clknet_4_4_0_clk));
 sky130_fd_sc_hd__inv_8 clkload5 (.A(clknet_4_6_0_clk));
 sky130_fd_sc_hd__inv_6 clkload6 (.A(clknet_4_7_0_clk));
 sky130_fd_sc_hd__inv_8 clkload7 (.A(clknet_4_8_0_clk));
 sky130_fd_sc_hd__clkinv_8 clkload8 (.A(clknet_4_9_0_clk));
 sky130_fd_sc_hd__clkinv_8 clkload9 (.A(clknet_4_10_0_clk));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input1 (.A(row[0]),
    .X(net1));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input10 (.A(signs[15]),
    .X(net10));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input100 (.A(x[39]),
    .X(net100));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input101 (.A(x[3]),
    .X(net101));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input102 (.A(x[40]),
    .X(net102));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input103 (.A(x[41]),
    .X(net103));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input104 (.A(x[42]),
    .X(net104));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input105 (.A(x[43]),
    .X(net105));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input106 (.A(x[44]),
    .X(net106));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input107 (.A(x[45]),
    .X(net107));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input108 (.A(x[46]),
    .X(net108));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input109 (.A(x[47]),
    .X(net109));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input11 (.A(signs[16]),
    .X(net11));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input110 (.A(x[48]),
    .X(net110));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input111 (.A(x[49]),
    .X(net111));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input112 (.A(x[4]),
    .X(net112));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input113 (.A(x[50]),
    .X(net113));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input114 (.A(x[51]),
    .X(net114));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input115 (.A(x[52]),
    .X(net115));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input116 (.A(x[53]),
    .X(net116));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input117 (.A(x[54]),
    .X(net117));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input118 (.A(x[55]),
    .X(net118));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input119 (.A(x[56]),
    .X(net119));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input12 (.A(signs[17]),
    .X(net12));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input120 (.A(x[57]),
    .X(net120));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input121 (.A(x[58]),
    .X(net121));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input122 (.A(x[59]),
    .X(net122));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input123 (.A(x[5]),
    .X(net123));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input124 (.A(x[60]),
    .X(net124));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input125 (.A(x[61]),
    .X(net125));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input126 (.A(x[62]),
    .X(net126));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input127 (.A(x[63]),
    .X(net127));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input128 (.A(x[6]),
    .X(net128));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input129 (.A(x[7]),
    .X(net129));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input13 (.A(signs[18]),
    .X(net13));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input130 (.A(x[8]),
    .X(net130));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input131 (.A(x[9]),
    .X(net131));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input14 (.A(signs[19]),
    .X(net14));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input15 (.A(signs[1]),
    .X(net15));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input16 (.A(signs[20]),
    .X(net16));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input17 (.A(signs[21]),
    .X(net17));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input18 (.A(signs[22]),
    .X(net18));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input19 (.A(signs[23]),
    .X(net19));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input2 (.A(row[1]),
    .X(net2));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input20 (.A(signs[24]),
    .X(net20));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input21 (.A(signs[25]),
    .X(net21));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input22 (.A(signs[26]),
    .X(net22));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input23 (.A(signs[27]),
    .X(net23));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input24 (.A(signs[28]),
    .X(net24));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input25 (.A(signs[29]),
    .X(net25));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input26 (.A(signs[2]),
    .X(net26));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input27 (.A(signs[30]),
    .X(net27));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input28 (.A(signs[31]),
    .X(net28));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input29 (.A(signs[32]),
    .X(net29));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input3 (.A(row[2]),
    .X(net3));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input30 (.A(signs[33]),
    .X(net30));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input31 (.A(signs[34]),
    .X(net31));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input32 (.A(signs[35]),
    .X(net32));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input33 (.A(signs[36]),
    .X(net33));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input34 (.A(signs[37]),
    .X(net34));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input35 (.A(signs[38]),
    .X(net35));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input36 (.A(signs[39]),
    .X(net36));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input37 (.A(signs[3]),
    .X(net37));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input38 (.A(signs[40]),
    .X(net38));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input39 (.A(signs[41]),
    .X(net39));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input4 (.A(signs[0]),
    .X(net4));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input40 (.A(signs[42]),
    .X(net40));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input41 (.A(signs[43]),
    .X(net41));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input42 (.A(signs[44]),
    .X(net42));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input43 (.A(signs[45]),
    .X(net43));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input44 (.A(signs[46]),
    .X(net44));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input45 (.A(signs[47]),
    .X(net45));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input46 (.A(signs[48]),
    .X(net46));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input47 (.A(signs[49]),
    .X(net47));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input48 (.A(signs[4]),
    .X(net48));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input49 (.A(signs[50]),
    .X(net49));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input5 (.A(signs[10]),
    .X(net5));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input50 (.A(signs[51]),
    .X(net50));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input51 (.A(signs[52]),
    .X(net51));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input52 (.A(signs[53]),
    .X(net52));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input53 (.A(signs[54]),
    .X(net53));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input54 (.A(signs[55]),
    .X(net54));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input55 (.A(signs[56]),
    .X(net55));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input56 (.A(signs[57]),
    .X(net56));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input57 (.A(signs[58]),
    .X(net57));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input58 (.A(signs[59]),
    .X(net58));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input59 (.A(signs[5]),
    .X(net59));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input6 (.A(signs[11]),
    .X(net6));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input60 (.A(signs[60]),
    .X(net60));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input61 (.A(signs[61]),
    .X(net61));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input62 (.A(signs[62]),
    .X(net62));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input63 (.A(signs[63]),
    .X(net63));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input64 (.A(signs[6]),
    .X(net64));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input65 (.A(signs[7]),
    .X(net65));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input66 (.A(signs[8]),
    .X(net66));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input67 (.A(signs[9]),
    .X(net67));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input68 (.A(x[0]),
    .X(net68));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input69 (.A(x[10]),
    .X(net69));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input7 (.A(signs[12]),
    .X(net7));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input70 (.A(x[11]),
    .X(net70));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input71 (.A(x[12]),
    .X(net71));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input72 (.A(x[13]),
    .X(net72));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input73 (.A(x[14]),
    .X(net73));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input74 (.A(x[15]),
    .X(net74));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input75 (.A(x[16]),
    .X(net75));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input76 (.A(x[17]),
    .X(net76));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input77 (.A(x[18]),
    .X(net77));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input78 (.A(x[19]),
    .X(net78));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input79 (.A(x[1]),
    .X(net79));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input8 (.A(signs[13]),
    .X(net8));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input80 (.A(x[20]),
    .X(net80));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input81 (.A(x[21]),
    .X(net81));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input82 (.A(x[22]),
    .X(net82));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input83 (.A(x[23]),
    .X(net83));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input84 (.A(x[24]),
    .X(net84));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input85 (.A(x[25]),
    .X(net85));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input86 (.A(x[26]),
    .X(net86));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input87 (.A(x[27]),
    .X(net87));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input88 (.A(x[28]),
    .X(net88));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input89 (.A(x[29]),
    .X(net89));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input9 (.A(signs[14]),
    .X(net9));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input90 (.A(x[2]),
    .X(net90));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input91 (.A(x[30]),
    .X(net91));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input92 (.A(x[31]),
    .X(net92));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input93 (.A(x[32]),
    .X(net93));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input94 (.A(x[33]),
    .X(net94));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input95 (.A(x[34]),
    .X(net95));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input96 (.A(x[35]),
    .X(net96));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input97 (.A(x[36]),
    .X(net97));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input98 (.A(x[37]),
    .X(net98));
 sky130_fd_sc_hd__clkdlybuf4s50_1 input99 (.A(x[38]),
    .X(net99));
 sky130_fd_sc_hd__clkdlybuf4s50_1 output132 (.A(net132),
    .X(result[0]));
 sky130_fd_sc_hd__clkdlybuf4s50_1 output133 (.A(net133),
    .X(result[10]));
 sky130_fd_sc_hd__clkdlybuf4s50_1 output134 (.A(net134),
    .X(result[11]));
 sky130_fd_sc_hd__clkdlybuf4s50_1 output135 (.A(net135),
    .X(result[1]));
 sky130_fd_sc_hd__clkdlybuf4s50_1 output136 (.A(net136),
    .X(result[2]));
 sky130_fd_sc_hd__clkdlybuf4s50_1 output137 (.A(net137),
    .X(result[3]));
 sky130_fd_sc_hd__clkdlybuf4s50_1 output138 (.A(net138),
    .X(result[4]));
 sky130_fd_sc_hd__clkdlybuf4s50_1 output139 (.A(net139),
    .X(result[5]));
 sky130_fd_sc_hd__clkdlybuf4s50_1 output140 (.A(net140),
    .X(result[6]));
 sky130_fd_sc_hd__clkdlybuf4s50_1 output141 (.A(net141),
    .X(result[7]));
 sky130_fd_sc_hd__clkdlybuf4s50_1 output142 (.A(net142),
    .X(result[8]));
 sky130_fd_sc_hd__clkdlybuf4s50_1 output143 (.A(net143),
    .X(result[9]));
 sky130_fd_sc_hd__buf_4 place147 (.A(_081_),
    .X(net147));
 sky130_fd_sc_hd__buf_4 place148 (.A(_195_),
    .X(net148));
 sky130_fd_sc_hd__buf_4 place149 (.A(_137_),
    .X(net149));
 sky130_fd_sc_hd__buf_4 place150 (.A(\row_q[0] ),
    .X(net150));
 sky130_fd_sc_hd__dfxtp_1 \result[0]$_DFF_P_  (.D(\dot.sum[0] ),
    .Q(net132),
    .CLK(clknet_4_10_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \result[10]$_DFF_P_  (.D(\dot.sum[10] ),
    .Q(net133),
    .CLK(clknet_4_14_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \result[11]$_DFF_P_  (.D(\dot.sum[11] ),
    .Q(net134),
    .CLK(clknet_4_12_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \result[1]$_DFF_P_  (.D(\dot.sum[1] ),
    .Q(net135),
    .CLK(clknet_4_10_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \result[2]$_DFF_P_  (.D(\dot.sum[2] ),
    .Q(net136),
    .CLK(clknet_4_10_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \result[3]$_DFF_P_  (.D(\dot.sum[3] ),
    .Q(net137),
    .CLK(clknet_4_10_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \result[4]$_DFF_P_  (.D(\dot.sum[4] ),
    .Q(net138),
    .CLK(clknet_4_11_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \result[5]$_DFF_P_  (.D(\dot.sum[5] ),
    .Q(net139),
    .CLK(clknet_4_11_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \result[6]$_DFF_P_  (.D(\dot.sum[6] ),
    .Q(net140),
    .CLK(clknet_4_11_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \result[7]$_DFF_P_  (.D(\dot.sum[7] ),
    .Q(net141),
    .CLK(clknet_4_11_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \result[8]$_DFF_P_  (.D(\dot.sum[8] ),
    .Q(net142),
    .CLK(clknet_4_11_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \result[9]$_DFF_P_  (.D(\dot.sum[9] ),
    .Q(net143),
    .CLK(clknet_4_14_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \row_q[0]$_DFF_P_  (.D(net1),
    .Q(\row_q[0] ),
    .CLK(clknet_4_6_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \row_q[1]$_DFF_P_  (.D(net2),
    .Q(\row_q[1] ),
    .CLK(clknet_4_6_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \row_q[2]$_DFF_P_  (.D(net3),
    .Q(\row_q[2] ),
    .CLK(clknet_4_5_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[0]$_DFF_P_  (.D(net4),
    .Q(\signs_q[0] ),
    .CLK(clknet_4_4_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[10]$_DFF_P_  (.D(net5),
    .Q(\signs_q[10] ),
    .CLK(clknet_4_5_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[11]$_DFF_P_  (.D(net6),
    .Q(\signs_q[11] ),
    .CLK(clknet_4_1_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[12]$_DFF_P_  (.D(net7),
    .Q(\signs_q[12] ),
    .CLK(clknet_4_0_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[13]$_DFF_P_  (.D(net8),
    .Q(\signs_q[13] ),
    .CLK(clknet_4_5_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[14]$_DFF_P_  (.D(net9),
    .Q(\signs_q[14] ),
    .CLK(clknet_4_6_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[15]$_DFF_P_  (.D(net10),
    .Q(\signs_q[15] ),
    .CLK(clknet_4_6_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[16]$_DFF_P_  (.D(net11),
    .Q(\signs_q[16] ),
    .CLK(clknet_4_4_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[17]$_DFF_P_  (.D(net12),
    .Q(\signs_q[17] ),
    .CLK(clknet_4_13_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[18]$_DFF_P_  (.D(net13),
    .Q(\signs_q[18] ),
    .CLK(clknet_4_5_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[19]$_DFF_P_  (.D(net14),
    .Q(\signs_q[19] ),
    .CLK(clknet_4_1_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[1]$_DFF_P_  (.D(net15),
    .Q(\signs_q[1] ),
    .CLK(clknet_4_7_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[20]$_DFF_P_  (.D(net16),
    .Q(\signs_q[20] ),
    .CLK(clknet_4_0_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[21]$_DFF_P_  (.D(net17),
    .Q(\signs_q[21] ),
    .CLK(clknet_4_5_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[22]$_DFF_P_  (.D(net18),
    .Q(\signs_q[22] ),
    .CLK(clknet_4_12_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[23]$_DFF_P_  (.D(net19),
    .Q(\signs_q[23] ),
    .CLK(clknet_4_4_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[24]$_DFF_P_  (.D(net20),
    .Q(\signs_q[24] ),
    .CLK(clknet_4_4_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[25]$_DFF_P_  (.D(net21),
    .Q(\signs_q[25] ),
    .CLK(clknet_4_12_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[26]$_DFF_P_  (.D(net22),
    .Q(\signs_q[26] ),
    .CLK(clknet_4_5_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[27]$_DFF_P_  (.D(net23),
    .Q(\signs_q[27] ),
    .CLK(clknet_4_1_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[28]$_DFF_P_  (.D(net24),
    .Q(\signs_q[28] ),
    .CLK(clknet_4_3_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[29]$_DFF_P_  (.D(net25),
    .Q(\signs_q[29] ),
    .CLK(clknet_4_5_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[2]$_DFF_P_  (.D(net26),
    .Q(\signs_q[2] ),
    .CLK(clknet_4_5_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[30]$_DFF_P_  (.D(net27),
    .Q(\signs_q[30] ),
    .CLK(clknet_4_7_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[31]$_DFF_P_  (.D(net28),
    .Q(\signs_q[31] ),
    .CLK(clknet_4_7_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[32]$_DFF_P_  (.D(net29),
    .Q(\signs_q[32] ),
    .CLK(clknet_4_4_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[33]$_DFF_P_  (.D(net30),
    .Q(\signs_q[33] ),
    .CLK(clknet_4_6_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[34]$_DFF_P_  (.D(net31),
    .Q(\signs_q[34] ),
    .CLK(clknet_4_5_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[35]$_DFF_P_  (.D(net32),
    .Q(\signs_q[35] ),
    .CLK(clknet_4_1_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[36]$_DFF_P_  (.D(net33),
    .Q(\signs_q[36] ),
    .CLK(clknet_4_3_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[37]$_DFF_P_  (.D(net34),
    .Q(\signs_q[37] ),
    .CLK(clknet_4_5_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[38]$_DFF_P_  (.D(net35),
    .Q(\signs_q[38] ),
    .CLK(clknet_4_7_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[39]$_DFF_P_  (.D(net36),
    .Q(\signs_q[39] ),
    .CLK(clknet_4_4_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[3]$_DFF_P_  (.D(net37),
    .Q(\signs_q[3] ),
    .CLK(clknet_4_1_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[40]$_DFF_P_  (.D(net38),
    .Q(\signs_q[40] ),
    .CLK(clknet_4_4_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[41]$_DFF_P_  (.D(net39),
    .Q(\signs_q[41] ),
    .CLK(clknet_4_6_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[42]$_DFF_P_  (.D(net40),
    .Q(\signs_q[42] ),
    .CLK(clknet_4_5_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[43]$_DFF_P_  (.D(net41),
    .Q(\signs_q[43] ),
    .CLK(clknet_4_1_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[44]$_DFF_P_  (.D(net42),
    .Q(\signs_q[44] ),
    .CLK(clknet_4_3_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[45]$_DFF_P_  (.D(net43),
    .Q(\signs_q[45] ),
    .CLK(clknet_4_5_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[46]$_DFF_P_  (.D(net44),
    .Q(\signs_q[46] ),
    .CLK(clknet_4_7_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[47]$_DFF_P_  (.D(net45),
    .Q(\signs_q[47] ),
    .CLK(clknet_4_6_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[48]$_DFF_P_  (.D(net46),
    .Q(\signs_q[48] ),
    .CLK(clknet_4_4_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[49]$_DFF_P_  (.D(net47),
    .Q(\signs_q[49] ),
    .CLK(clknet_4_7_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[4]$_DFF_P_  (.D(net48),
    .Q(\signs_q[4] ),
    .CLK(clknet_4_0_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[50]$_DFF_P_  (.D(net49),
    .Q(\signs_q[50] ),
    .CLK(clknet_4_5_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[51]$_DFF_P_  (.D(net50),
    .Q(\signs_q[51] ),
    .CLK(clknet_4_1_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[52]$_DFF_P_  (.D(net51),
    .Q(\signs_q[52] ),
    .CLK(clknet_4_0_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[53]$_DFF_P_  (.D(net52),
    .Q(\signs_q[53] ),
    .CLK(clknet_4_5_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[54]$_DFF_P_  (.D(net53),
    .Q(\signs_q[54] ),
    .CLK(clknet_4_7_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[55]$_DFF_P_  (.D(net54),
    .Q(\signs_q[55] ),
    .CLK(clknet_4_6_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[56]$_DFF_P_  (.D(net55),
    .Q(\signs_q[56] ),
    .CLK(clknet_4_4_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[57]$_DFF_P_  (.D(net56),
    .Q(\signs_q[57] ),
    .CLK(clknet_4_7_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[58]$_DFF_P_  (.D(net57),
    .Q(\signs_q[58] ),
    .CLK(clknet_4_5_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[59]$_DFF_P_  (.D(net58),
    .Q(\signs_q[59] ),
    .CLK(clknet_4_1_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[5]$_DFF_P_  (.D(net59),
    .Q(\signs_q[5] ),
    .CLK(clknet_4_5_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[60]$_DFF_P_  (.D(net60),
    .Q(\signs_q[60] ),
    .CLK(clknet_4_0_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[61]$_DFF_P_  (.D(net61),
    .Q(\signs_q[61] ),
    .CLK(clknet_4_5_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[62]$_DFF_P_  (.D(net62),
    .Q(\signs_q[62] ),
    .CLK(clknet_4_7_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[63]$_DFF_P_  (.D(net63),
    .Q(\signs_q[63] ),
    .CLK(clknet_4_4_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[6]$_DFF_P_  (.D(net64),
    .Q(\signs_q[6] ),
    .CLK(clknet_4_7_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[7]$_DFF_P_  (.D(net65),
    .Q(\signs_q[7] ),
    .CLK(clknet_4_5_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[8]$_DFF_P_  (.D(net66),
    .Q(\signs_q[8] ),
    .CLK(clknet_4_4_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \signs_q[9]$_DFF_P_  (.D(net67),
    .Q(\signs_q[9] ),
    .CLK(clknet_4_7_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[0]$_DFF_P_  (.D(net68),
    .Q(\dot.activations[0] ),
    .CLK(clknet_4_10_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[10]$_DFF_P_  (.D(net69),
    .Q(\dot.activations[10] ),
    .CLK(clknet_4_10_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[11]$_DFF_P_  (.D(net70),
    .Q(\dot.activations[11] ),
    .CLK(clknet_4_8_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[12]$_DFF_P_  (.D(net71),
    .Q(\dot.activations[12] ),
    .CLK(clknet_4_8_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[13]$_DFF_P_  (.D(net72),
    .Q(\dot.activations[13] ),
    .CLK(clknet_4_8_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[14]$_DFF_P_  (.D(net73),
    .Q(\dot.activations[14] ),
    .CLK(clknet_4_8_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[15]$_DFF_P_  (.D(net74),
    .Q(\dot.activations[15] ),
    .CLK(clknet_4_8_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[16]$_DFF_P_  (.D(net75),
    .Q(\dot.activations[16] ),
    .CLK(clknet_4_3_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[17]$_DFF_P_  (.D(net76),
    .Q(\dot.activations[17] ),
    .CLK(clknet_4_0_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[18]$_DFF_P_  (.D(net77),
    .Q(\dot.activations[18] ),
    .CLK(clknet_4_0_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[19]$_DFF_P_  (.D(net78),
    .Q(\dot.activations[19] ),
    .CLK(clknet_4_3_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[1]$_DFF_P_  (.D(net79),
    .Q(\dot.activations[1] ),
    .CLK(clknet_4_9_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[20]$_DFF_P_  (.D(net80),
    .Q(\dot.activations[20] ),
    .CLK(clknet_4_0_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[21]$_DFF_P_  (.D(net81),
    .Q(\dot.activations[21] ),
    .CLK(clknet_4_0_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[22]$_DFF_P_  (.D(net82),
    .Q(\dot.activations[22] ),
    .CLK(clknet_4_12_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[23]$_DFF_P_  (.D(net83),
    .Q(\dot.activations[23] ),
    .CLK(clknet_4_4_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[24]$_DFF_P_  (.D(net84),
    .Q(\dot.activations[24] ),
    .CLK(clknet_4_2_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[25]$_DFF_P_  (.D(net85),
    .Q(\dot.activations[25] ),
    .CLK(clknet_4_0_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[26]$_DFF_P_  (.D(net86),
    .Q(\dot.activations[26] ),
    .CLK(clknet_4_0_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[27]$_DFF_P_  (.D(net87),
    .Q(\dot.activations[27] ),
    .CLK(clknet_4_0_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[28]$_DFF_P_  (.D(net88),
    .Q(\dot.activations[28] ),
    .CLK(clknet_4_0_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[29]$_DFF_P_  (.D(net89),
    .Q(\dot.activations[29] ),
    .CLK(clknet_4_1_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[2]$_DFF_P_  (.D(net90),
    .Q(\dot.activations[2] ),
    .CLK(clknet_4_8_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[30]$_DFF_P_  (.D(net91),
    .Q(\dot.activations[30] ),
    .CLK(clknet_4_1_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[31]$_DFF_P_  (.D(net92),
    .Q(\dot.activations[31] ),
    .CLK(clknet_4_9_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[32]$_DFF_P_  (.D(net93),
    .Q(\dot.activations[32] ),
    .CLK(clknet_4_2_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[33]$_DFF_P_  (.D(net94),
    .Q(\dot.activations[33] ),
    .CLK(clknet_4_2_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[34]$_DFF_P_  (.D(net95),
    .Q(\dot.activations[34] ),
    .CLK(clknet_4_2_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[35]$_DFF_P_  (.D(net96),
    .Q(\dot.activations[35] ),
    .CLK(clknet_4_2_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[36]$_DFF_P_  (.D(net97),
    .Q(\dot.activations[36] ),
    .CLK(clknet_4_2_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[37]$_DFF_P_  (.D(net98),
    .Q(\dot.activations[37] ),
    .CLK(clknet_4_2_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[38]$_DFF_P_  (.D(net99),
    .Q(\dot.activations[38] ),
    .CLK(clknet_4_3_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[39]$_DFF_P_  (.D(net100),
    .Q(\dot.activations[39] ),
    .CLK(clknet_4_9_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[3]$_DFF_P_  (.D(net101),
    .Q(\dot.activations[3] ),
    .CLK(clknet_4_9_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[40]$_DFF_P_  (.D(net102),
    .Q(\dot.activations[40] ),
    .CLK(clknet_4_15_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[41]$_DFF_P_  (.D(net103),
    .Q(\dot.activations[41] ),
    .CLK(clknet_4_15_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[42]$_DFF_P_  (.D(net104),
    .Q(\dot.activations[42] ),
    .CLK(clknet_4_15_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[43]$_DFF_P_  (.D(net105),
    .Q(\dot.activations[43] ),
    .CLK(clknet_4_15_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[44]$_DFF_P_  (.D(net106),
    .Q(\dot.activations[44] ),
    .CLK(clknet_4_13_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[45]$_DFF_P_  (.D(net107),
    .Q(\dot.activations[45] ),
    .CLK(clknet_4_13_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[46]$_DFF_P_  (.D(net108),
    .Q(\dot.activations[46] ),
    .CLK(clknet_4_13_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[47]$_DFF_P_  (.D(net109),
    .Q(\dot.activations[47] ),
    .CLK(clknet_4_12_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[48]$_DFF_P_  (.D(net110),
    .Q(\dot.activations[48] ),
    .CLK(clknet_4_15_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[49]$_DFF_P_  (.D(net111),
    .Q(\dot.activations[49] ),
    .CLK(clknet_4_15_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[4]$_DFF_P_  (.D(net112),
    .Q(\dot.activations[4] ),
    .CLK(clknet_4_9_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[50]$_DFF_P_  (.D(net113),
    .Q(\dot.activations[50] ),
    .CLK(clknet_4_15_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[51]$_DFF_P_  (.D(net114),
    .Q(\dot.activations[51] ),
    .CLK(clknet_4_15_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[52]$_DFF_P_  (.D(net115),
    .Q(\dot.activations[52] ),
    .CLK(clknet_4_13_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[53]$_DFF_P_  (.D(net116),
    .Q(\dot.activations[53] ),
    .CLK(clknet_4_13_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[54]$_DFF_P_  (.D(net117),
    .Q(\dot.activations[54] ),
    .CLK(clknet_4_12_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[55]$_DFF_P_  (.D(net118),
    .Q(\dot.activations[55] ),
    .CLK(clknet_4_13_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[56]$_DFF_P_  (.D(net119),
    .Q(\dot.activations[56] ),
    .CLK(clknet_4_15_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[57]$_DFF_P_  (.D(net120),
    .Q(\dot.activations[57] ),
    .CLK(clknet_4_14_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[58]$_DFF_P_  (.D(net121),
    .Q(\dot.activations[58] ),
    .CLK(clknet_4_14_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[59]$_DFF_P_  (.D(net122),
    .Q(\dot.activations[59] ),
    .CLK(clknet_4_14_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[5]$_DFF_P_  (.D(net123),
    .Q(\dot.activations[5] ),
    .CLK(clknet_4_8_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[60]$_DFF_P_  (.D(net124),
    .Q(\dot.activations[60] ),
    .CLK(clknet_4_14_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[61]$_DFF_P_  (.D(net125),
    .Q(\dot.activations[61] ),
    .CLK(clknet_4_14_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[62]$_DFF_P_  (.D(net126),
    .Q(\dot.activations[62] ),
    .CLK(clknet_4_14_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[63]$_DFF_P_  (.D(net127),
    .Q(\dot.activations[63] ),
    .CLK(clknet_4_14_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[6]$_DFF_P_  (.D(net128),
    .Q(\dot.activations[6] ),
    .CLK(clknet_4_9_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[7]$_DFF_P_  (.D(net129),
    .Q(\dot.activations[7] ),
    .CLK(clknet_4_2_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[8]$_DFF_P_  (.D(net130),
    .Q(\dot.activations[8] ),
    .CLK(clknet_4_10_0_clk));
 sky130_fd_sc_hd__dfxtp_1 \x_q[9]$_DFF_P_  (.D(net131),
    .Q(\dot.activations[9] ),
    .CLK(clknet_4_8_0_clk));
endmodule
