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

entity IDELAYE2_ISERDES is
Generic
(
    P : integer := 4;
    S : integer := 4;
    -- Generics para IDELAYE2
    DELAY_SRC        : string  := "IDATAIN";
    REFCLK_FREQUENCY : real    := 200.0;
    -- Generics para ISERDES
    DATA_RATE        : string  := "DDR";
    IOBDELAY         : string  := "BOTH"
);
Port 
( 
    RST         : IN  STD_LOGIC; -- 1-bit input: Reset registered input
    CLK         : IN  STD_LOGIC; -- 1-bit input: Clock input                                                
    CLKB        : IN  STD_LOGIC; -- 1-bit input: High-speed secondary clock
    CLKDIV      : IN  STD_LOGIC; -- 1-bit input: Divided clock
    CE          : IN  STD_LOGIC_VECTOR(P - 1 downto 0); -- 1-bit input: Active high enable increment/decrement input                         
    INC         : IN  STD_LOGIC_VECTOR(P - 1 downto 0); -- 1-bit input: Increment / Decrement tap delay input                       
    BITSLIP     : IN  STD_LOGIC_VECTOR(P - 1 downto 0); -- 1-bit input: For BitSlip (Bit word alignment)
    DATAIN      : IN  STD_LOGIC_VECTOR(P - 1 downto 0); -- 1-bit input: Data input                     
    IDATAIN     : IN  STD_LOGIC_VECTOR(P - 1 downto 0); -- 1-bit input: Data input from the I/O                                   
    CNTVALUEOUT : OUT std_logic_matrix(P - 1 downto 0); -- 5-bit output: Counter value output                        
    IDATAOUT    : OUT std_logic_data(P - 1 downto 0)    -- 1-bit output: Delayed data output                                

    
);
end IDELAYE2_ISERDES;

architecture Behavioral of IDELAYE2_ISERDES is

    -- signal D_wire    : STD_LOGIC_VECTOR(P - 1 downto 0); -- 1-bit input: Data input
    signal DDLY_wire : STD_LOGIC_VECTOR(P - 1 downto 0); -- 1-bit input: Serial data from IDELAYE2
    -- signal SHIFTIN1  : STD_LOGIC_VECTOR(P - 1 downto 0);
    -- signal SHIFTIN2  : STD_LOGIC_VECTOR(P - 1 downto 0);
    -- signal SHIFTOUT1 : STD_LOGIC_VECTOR(P - 1 downto 0);
    -- signal SHIFTOUT2 : STD_LOGIC_VECTOR(P - 1 downto 0);

begin

    GEN_IDELAYE2: for i in 0 to P-1 generate
        IDELAYE2_wrapper_inst : IDELAYE2_wrapper
        Generic map
        (
            DELAY_SRC        => DELAY_SRC       ,
            REFCLK_FREQUENCY => REFCLK_FREQUENCY,          
            IOBDELAY         => IOBDELAY              
        )
        Port map
        (
            RST         => RST           ,
            CLK         => CLKDIV        ,           
            CE          => CE(i)         ,                         
            INC         => INC(i)        ,                
            DATAIN      => '0'           ,       
            IDATAIN     => IDATAIN(i)    ,              
            CNTVALUEOUT => CNTVALUEOUT(i),                   
            DATAOUT     => DDLY_wire(i)                                
        );
    end generate GEN_IDELAYE2;
    
    -- First Trx bit is the LSB --> 
    GEN_ISERDES2: for i in 0 to P-1 generate
        ------------------------------------------------------------------------
        GEN_MASTER: if P <= 8 generate
            ISERDES2_Master_Inst : ISERDES2_Master
                Generic Map
                (
                    DATA_RATE   => DATA_RATE,
                    DATA_WIDTH  => S        ,
                    IOBDELAY    => IOBDELAY
                )
                Port Map
                (
                    RST       => RST            ,
                    CLK       => CLK            , -- 1-bit input: High-speed clock
                    CLKB      => CLKB           , -- 1-bit input: High-speed secondary clock
                    CLKDIV    => CLKDIV         , -- 1-bit input: Divided clock
                    D         => '0'            , -- 1-bit input: Data input
                    DDLY      => DDLY_wire(i)   , -- 1-bit input: Serial data from IDELAYE2
                    BITSLIP   => BITSLIP(i),
                    IDATAOUT  => IDATAOUT (i)
                );
        end generate GEN_MASTER;
        ------------------------------------------------------------------------
        GEN_MASTER_SLAVE: IF P > 8 generate
            ISERDES2_MasterSlave_Inst : ISERDES2_MasterSlave
                Generic Map
                (
                    DATA_RATE   => DATA_RATE,
                    DATA_WIDTH  => S        ,
                    IOBDELAY    => IOBDELAY   
                )
                Port Map
                (
                    RST       => RST            ,
                    CLK       => CLK            , -- 1-bit input: High-speed clock
                    CLKB      => CLKB           , -- 1-bit input: High-speed secondary clock
                    CLKDIV    => CLKDIV         , -- 1-bit input: Divided clock
                    D         => '0'            , -- 1-bit input: Data input
                    DDLY      => DDLY_wire(i)   , -- 1-bit input: Serial data from IDELAYE2
                    BITSLIP   => BITSLIP(i),
                    IDATAOUT  => IDATAOUT (i)
                );
        end generate GEN_MASTER_SLAVE;
        ------------------------------------------------------------------------
    end generate GEN_ISERDES2;

end Behavioral;