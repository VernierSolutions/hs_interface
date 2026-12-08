`timescale 1ns / 1ps

module tb_LvdsCapturer;

    //***************************************************************************//
    //                             Declaracion de Relojes                        //
    //***************************************************************************//
    localparam int REF_CLK_FREQ  = 0_200_000_000;
    localparam int FAST_CLK_FREQ = 0_600_000_000;
    localparam int FPGA_CLK_FREQ = (2.0*FAST_CLK_FREQ) / S;

    //***************************************************************************//
    //                          Declaracion de parametros                        //
    //***************************************************************************//
    parameter int S = 8;
    parameter int P = 4;
    parameter int W = S * P;
    
    real PHASES [P-1:0];
    initial begin
        PHASES [0] = 0.0;
		for (int i = 1; i < P; i++)
            PHASES [i] = PHASES [i-1] + (360.0/P); 
	end
	
    logic[P*S-1:0] PATTERN;
    logic RST;        
    logic REF_CLK;    
    logic CLK_P;      
    logic CLK_N;      
    logic FPGA_CLK;   
    logic [P-1:0]DATA_IN_P;  
    logic [P-1:0]DATA_IN_N;
    logic [1:0]PATTERN_SEL;
    logic CALIB_DONE;
    logic [P-1:0]DATA_OUT;             
    logic FCLK;
    logic [P*S - 1:0]Q;

    logic MMCM_PWRDWN = 0;
    logic MMCM_LOCKED;
    logic MMCM_RST;
    logic CLKOUT0;
    logic CLKOUT1;
    logic CLKOUT2;
    logic CLKOUT3;
    
    //***************************************************************************//
    //                             Declaracion de Relojes                        //
    //***************************************************************************//
    parameter int CLKIN1_FREQ    = FAST_CLK_FREQ;
    parameter CLKIN1_PERIOD      = (1.0 / FAST_CLK_FREQ) * 1_000_000_000 / 2.0;
    parameter CLKOUT0_PERIOD     = (1.0 / FPGA_CLK_FREQ) * 1_000_000_000 / 2.0;
    parameter CLKOUT0_PHASE      = 0.0;
    parameter CLKOUT0_DUTY_CYCLE = 0.5;
    parameter CLKOUT1_PERIOD     = 0.0;
    parameter CLKOUT1_PHASE      = 0.0;
    parameter CLKOUT1_DUTY_CYCLE = 0.5;
    parameter CLKOUT2_PERIOD     = 0.0;
    parameter CLKOUT2_PHASE      = 0.0;
    parameter CLKOUT2_DUTY_CYCLE = 0.5;
    parameter CLKOUT3_PERIOD     = 0.0;
    parameter CLKOUT3_PHASE      = 0.0;
    parameter CLKOUT3_DUTY_CYCLE = 0.5;
    //********************************* FAST_CLK *********************************//
    localparam FAST_CLK_SEMI_PERIOD = (1.0 / FAST_CLK_FREQ) * 1_000_000_000 / 2.0;
    initial begin
        CLK_P = 1;
    end
    always #FAST_CLK_SEMI_PERIOD CLK_P = ~CLK_P;
    assign CLK_N = ~CLK_P;
    //********************************* REF_CLK *********************************//
    localparam REF_CLK_SEMI_PERIOD = (1.0 / REF_CLK_FREQ) * 1_000_000_000 / 2.0;
    initial begin
        REF_CLK = 1;
    end
    always #REF_CLK_SEMI_PERIOD REF_CLK = ~REF_CLK;
    //***************************************************************************//
    MCMM4_BASE_wrapper
    #(
       .CLKIN1_PERIOD     (CLKIN1_PERIOD     ),
       .CLKOUT0_PERIOD    (CLKOUT0_PERIOD    ),
       .CLKOUT0_PHASE     (CLKOUT0_PHASE     ),
       .CLKOUT0_DUTY_CYCLE(CLKOUT0_DUTY_CYCLE),
       .CLKOUT1_PERIOD    (CLKOUT1_PERIOD    ),
       .CLKOUT1_PHASE     (CLKOUT1_PHASE     ),
       .CLKOUT1_DUTY_CYCLE(CLKOUT1_DUTY_CYCLE),
       .CLKOUT2_PERIOD    (CLKOUT2_PERIOD    ),
       .CLKOUT2_PHASE     (CLKOUT2_PHASE     ),
       .CLKOUT2_DUTY_CYCLE(CLKOUT2_DUTY_CYCLE),
       .CLKOUT3_PERIOD    (CLKOUT3_PERIOD    ),
       .CLKOUT3_PHASE     (CLKOUT3_PHASE     ),
       .CLKOUT3_DUTY_CYCLE(CLKOUT3_DUTY_CYCLE)
    )
    MCMM4_BASE_inst 
    (
       .RST     (MMCM_RST   ), // 1-bit input : Reset
       .PWRDWN  (MMCM_PWRDWN), // 1-bit input: Power-down
       .CLKIN1_p(CLK_P      ), // 1-bit input : reference p clock
       .CLKIN1_n(CLK_N      ), // 1-bit input : reference n clock
       .LOCKED  (MMCM_LOCKED), // 1-bit output: LOCK
       .CLKOUT0 (FPGA_CLK   ), // 1-bit output: Output Clock 0
       .CLKOUT1 (CLKOUT1    ), // 1-bit output: Output Clock 1
       .CLKOUT2 (CLKOUT2    ), // 1-bit output: Output Clock 2
       .CLKOUT3 (CLKOUT3    )  // 1-bit output: Output Clock 3
    );
    //***************************************************************************//
    LvdsGen
    #(
        .CLK_SEMI_PERIOD(FAST_CLK_SEMI_PERIOD),
        .CYCLE_INIT     (0                   ),          
        .S              (S                   ),   
        .P              (P                   )         
    )
    DUT_LvdsGen 
    (
        .PHASES     (PHASES)     ,    
        .clk        (CLK_P)      ,   
        .fclk       (FCLK)       ,    
        .pattern_sel(PATTERN_SEL),
        .out        (DATA_OUT)   ,
        .out_PATTERN(PATTERN)
    );
    //***************************************************************************//
    assign DATA_IN_P = DATA_OUT;
    assign DATA_IN_N = ~DATA_OUT;
    LvdsCapturer
    #(
        .S(S),                            
        .P(P),                            
        //  Generics para IDELAYE2
        .DELAY_SRC        ("IDATAIN"),
        .REFCLK_FREQUENCY (200.0    ),
        //  Generics para ISERDES
        .DATA_RATE  ("DDR"),
        .IOBDELAY   ("BOTH")
    )
    DUT_LvdsCapturer
    ( 
        .RST        (RST        ),
        .REF_CLK    (REF_CLK    ),
        .CLK_P      (CLK_P      ),
        .CLK_N      (CLK_N      ),
        .CLKDIV     (FPGA_CLK   ),
        .FPGA_CLK   (FPGA_CLK   ),
        .DATA_IN_P  (DATA_IN_P  ),
        .DATA_IN_N  (DATA_IN_N  ),
        .PATTERN    (PATTERN    ), 
        .PATTERN_SEL(PATTERN_SEL), 
        .CALIB_DONE (CALIB_DONE ),
        .Q          (Q          ) 
    );
    
    // 3. Bloque de estímulos
    initial begin
        MMCM_RST = 1;
        #(FAST_CLK_SEMI_PERIOD * 200);
        MMCM_RST = 0;
        fork
        
        join_none
    end

    initial begin
        RST = 1;
        #(CLKOUT0_PERIOD * 200);
        RST = 0 | ~MMCM_LOCKED;
        fork
        
        join_none
    end
    
    initial begin
        forever begin
            #100us; // Espera 100 microsegundos de tiempo simulado
            $display("sim in progress... [Tiempo: %t]", $time);
        end
    end

endmodule