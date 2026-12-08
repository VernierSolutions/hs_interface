----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 26/15/2026 06:50:59 AM
-- Design Name: 
-- Module Name: LvdsCapturer - Behavioral
-- Project Name: 
-- Target Devices: 
-- Tool Versions: 
-- Description: 
-- 
-- Dependencies: 
-- 
-- Revision:
-- Revision 0.01 - File Created
-- Additional Comments:
-- 
----------------------------------------------------------------------------------

-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
Library UNISIM;
use UNISIM.vcomponents.all;

library tools;
use tools.Hw_LvdsCapturer.all;

entity LvdsCapturer is
Generic
(
    P : integer := 2;
    S : integer := 8;
    -- Generics para IDELAYE2
    DELAY_SRC        : string  := "IDATAIN";
    REFCLK_FREQUENCY : real    := 200.0;
    -- Generics para ISERDES
    DATA_RATE        : string  := "DDR";
    IOBDELAY         : string  := "BOTH"
);
Port 
( 
    RST         : in  STD_LOGIC;
    REF_CLK     : in  STD_LOGIC;
    CLK_P       : in  STD_LOGIC;
    CLK_N       : in  STD_LOGIC;
    CLKDIV      : IN  STD_LOGIC; -- 1-bit input: Divided clock
    FPGA_CLK    : in  STD_LOGIC;
    DATA_IN_P   : in  STD_LOGIC_VECTOR(P - 1 downto 0);
    DATA_IN_N   : in  STD_LOGIC_VECTOR(P - 1 downto 0);
    PATTERN     : in  STD_LOGIC_VECTOR(P*S - 1 downto 0);
    PATTERN_SEL : out STD_LOGIC_VECTOR(1 downto 0);
    CALIB_DONE  : out std_logic;
    Q           : out std_logic_vector(P*S-1 downto 0)
);
end LvdsCapturer;

architecture Behavioral of LvdsCapturer is


    signal CLK, CLKB, IDELAY_RDY : STD_LOGIC;
    signal IDATAIN   : STD_LOGIC_VECTOR(P - 1 downto 0);
    signal IDATAOUT  : std_logic_data(P - 1 downto 0); -- 1-bit input: Internal delay data input

    -- Senyales para IDELAYE
    -- type std_logic_matrix is array (P - 1 downto 0) of std_logic_vector(4 downto 0); 
    signal CNTVALUEOUT : std_logic_matrix(P - 1 downto 0); -- 5-bit output: Counter value output                                               
    signal C           : STD_LOGIC_VECTOR(P - 1 downto 0); -- 1-bit input: Clock input                                 
    signal CE_wire     : STD_LOGIC_VECTOR(P - 1 downto 0); -- 1-bit input: Active high enable increment/decrement input
    signal INC_wire    : STD_LOGIC_VECTOR(P - 1 downto 0); -- 1-bit input: Increment / Decrement tap delay input
    signal BITSLIP_wire : STD_LOGIC_VECTOR(P - 1 downto 0); -- 1-bit input: Increment / Decrement tap delay input
    -- signal PATTERN_SEL_wire : STD_LOGIC_VECTOR(P - 1 downto 0);
    signal CINVCTRL    : STD_LOGIC_VECTOR(P - 1 downto 0); -- 1-bit input: Dynamic clock inversion input                                                                    
    signal INC         : STD_LOGIC_VECTOR(P - 1 downto 0); -- 1-bit input: Increment / Decrement tap delay input          
    signal LDPIPEEN    : STD_LOGIC_VECTOR(P - 1 downto 0); -- 1-bit input: Enable PIPELINE register to load data input     
    
    
begin

    FAST_CLK_IBUFDS_DIFF_OUT : IBUFDS_DIFF_OUT
    generic map 
    (
        DIFF_TERM    => FALSE,    -- Differential Termination
        IBUF_LOW_PWR => TRUE,     -- Low power (TRUE) vs. performance (FALSE) setting for referenced I/O standards
        IOSTANDARD   => "DEFAULT" -- Specify the input I/O standard
    ) 
    port map 
    (
        I  => CLK_P, -- Diff_p buffer input (connect directly to top-level port)
        IB => CLK_N, -- Diff_n buffer input (connect directly to top-level port)
        O  => CLK,   -- Buffer diff_p output
        OB => CLKB   -- Buffer diff_n output
    );

    GENERATE_DATA_IBUFDS : for i in 0 to P - 1 generate
        DATA_IBUFDS : IBUFDS
        generic map 
        (
            DIFF_TERM    => FALSE, -- Differential Termination
            IBUF_LOW_PWR => TRUE,  -- Low power (TRUE) vs. performance (FALSE) setting for referenced I/O standards
            IOSTANDARD   => "DEFAULT"
        )
        port map 
        (
            I  => DATA_IN_P(i), -- Diff_p buffer input (connect directly to top-level port)
            IB => DATA_IN_N(i), -- Diff_n buffer input (connect directly to top-level port)
            O  => IDATAIN(i)    -- Buffer output
        );
    end generate GENERATE_DATA_IBUFDS;

    IDELAYCTRL_inst : IDELAYCTRL
    port map 
    (
        RST    => RST,       -- 1-bit input: Active high reset input
        REFCLK => REF_CLK,   -- 1-bit input: Reference clock input
        RDY    => IDELAY_RDY -- 1-bit output: Ready output
    );
    -- End of IDELAYCTRL_inst instantiation

    GEN_IDELAYE2_ISERDES : IDELAYE2_ISERDES
    Generic map
    (
        P => P,
        S => S,
        -- Generics para IDELAYE2
        DELAY_SRC        => DELAY_SRC       ,
        REFCLK_FREQUENCY => REFCLK_FREQUENCY,
        -- Generics para ISERDES
        DATA_RATE        => DATA_RATE  ,
        IOBDELAY         => IOBDELAY   
    )
    Port map
    ( 
        RST         => RST             , -- 1-bit input: Reset registered input
        CLK         => CLK             , -- 1-bit input: Clock input                                                
        CLKB        => CLKB            , -- 1-bit input: High-speed secondary clock
        CLKDIV      => CLKDIV          , -- 1-bit input: Divided clock
        CE          => CE_wire         , -- 1-bit input: Active high enable increment/decrement input                         
        INC         => INC_wire        , -- 1-bit input: Increment / Decrement tap delay input
        BITSLIP     => BITSLIP_wire    ,                       
        DATAIN      => (others => '0') , -- 1-bit input: Data input                     
        IDATAIN     => IDATAIN         , -- 1-bit input: Data input from the I/O                                   
        CNTVALUEOUT => CNTVALUEOUT     , -- 5-bit output: Counter value output                        
        IDATAOUT    => IDATAOUT          -- 1-bit output: Delayed data output                                
    );


    FsmControl_inst : FsmControl
    Generic map
    (
        P => P,
        S => S
    )
    Port map
    ( 
        PATTERN      => PATTERN ,                                                   
        RESET        => RST     ,                                                                                     
        FPGA_CLK     => FPGA_CLK,                                                   
        IDATAIN      => IDATAOUT ,                                                   
        IDELAY_RDY   => IDELAY_RDY,
        
        CNTVALUEOUT  => CNTVALUEOUT,
        CE           => CE_wire         , -- 1-bit input: Active high enable increment/decrement input
        INC          => INC_wire        , -- 1-bit input: Increment / Decrement tap delay input

        BITSLIP      => BITSLIP_wire    , -- 1-bit input: Active high enable increment/decrement input
    
        PATTERN_SEL => PATTERN_SEL,
        CALIBRATION_DONE => CALIB_DONE,
        Q => Q
    );

end Behavioral;
