`timescale 1ns / 1ps

module tb_LvdsGen;

    parameter int CYCLE_INIT = 0;
    parameter int P = 4;
    parameter int S = 4;
    parameter logic [P-1:0][S-1:0] PATTERN = 16'b1100_1100_1100_1100;
    parameter real PHASES [P-1:0] = '{15.0, 200, 0.0, 54.86};

    logic REF_CLK, FCLK;  
    logic [P-1:0]DATA_OUT;             
    
    logic [1:0]pattern_sel = 0;

    //********************** RELOJ A **********************//
    localparam int CLK_FREQ = 800_000_000;
    localparam CLK_SEMI_PERIOD = (1.0 / CLK_FREQ) * 1_000_000_000 / 2.0;
    initial begin
        if ((CYCLE_INIT % 2) == 0) begin
            REF_CLK = 1;
        end else begin
            REF_CLK = 0;
        end
    end
    always #CLK_SEMI_PERIOD REF_CLK = ~REF_CLK;
    
    always #32768 pattern_sel = (pattern_sel == 2) ? 0 : pattern_sel + 1;
    LvdsGen
    #(
        .CLK_SEMI_PERIOD(CLK_SEMI_PERIOD),
        .CYCLE_INIT(CYCLE_INIT),
        .S(S),
        .P(P),
        // .PATTERN(PATTERN),
        .PHASES(PHASES)
    )
    dut_inst 
    (
        .clk (REF_CLK ),
        .fclk(FCLK    ),
        .pattern_sel(pattern_sel),
        .out (DATA_OUT)
    );

endmodule