-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
Library UNISIM;
use UNISIM.vcomponents.all;

entity IDELAYE2_wrapper is
Generic
    (
        DELAY_SRC        : string  := "IDATAIN";
        REFCLK_FREQUENCY : real    := 200.0;
        IOBDELAY         : string  := "BOTH"
    );
    Port 
    (
        RST         : IN  STD_LOGIC; -- 1-bit input: Reset registered input
        CLK         : IN  STD_LOGIC; -- 1-bit input: Clock input                                                
        CE          : IN  STD_LOGIC; -- 1-bit input: Active high enable increment/decrement input                         
        INC         : IN  STD_LOGIC; -- 1-bit input: Increment / Decrement tap delay input                       
        DATAIN      : IN  STD_LOGIC; -- 1-bit input: Data input
        IDATAIN     : IN  STD_LOGIC; -- 1-bit input: Data input from the I/O                                   
        CNTVALUEOUT : OUT STD_LOGIC_VECTOR(4 downto 0); -- 5-bit output: Counter value output                        
        DATAOUT     : OUT STD_LOGIC  -- 1-bit output: Delayed data output                                
    );
end IDELAYE2_wrapper;

architecture behavioral of IDELAYE2_wrapper is

begin

    DELAYE2_inst : IDELAYE2
    generic map 
    (
        CINVCTRL_SEL          => "FALSE",          -- Enable dynamic clock inversion (FALSE, TRUE)
        DELAY_SRC             => DELAY_SRC,        -- Delay input (IDATAIN, DATAIN)
        HIGH_PERFORMANCE_MODE => "FALSE",          -- Reduced jitter ("TRUE"), Reduced power ("FALSE")
        IDELAY_TYPE           => "VARIABLE",       -- FIXED, VARIABLE, VAR_LOAD, VAR_LOAD_PIPE
        IDELAY_VALUE          => 0,                -- Input delay tap setting (0-31)
        PIPE_SEL              => "FALSE",          -- Select pipelined mode, FALSE, TRUE
        REFCLK_FREQUENCY      => REFCLK_FREQUENCY, -- IDELAYCTRL clock input frequency in MHz (190.0-210.0, 290.0-310.0).
        SIGNAL_PATTERN        => "DATA"            -- DATA, CLOCK input signal
    )
    port map 
    (
        CNTVALUEOUT => CNTVALUEOUT, -- 5-bit output: Counter value output                        
        DATAOUT     => DATAOUT,     -- 1-bit output: Delayed data output                                
        C           => CLK,         -- 1-bit input: Clock input                                                
        CE          => CE,          -- 1-bit input: Active high enable increment/decrement input                         
        CINVCTRL    => '0',         -- 1-bit input: Dynamic clock inversion input                                  
        CNTVALUEIN  => "00000",     -- 5-bit input: Counter value input                                           
        DATAIN      => DATAIN,      -- 1-bit input: Internal delay data input                                      
        IDATAIN     => IDATAIN,     -- 1-bit input: Data input from the I/O                                   
        INC         => INC,         -- 1-bit input: Increment / Decrement tap delay input                       
        LD          => '0',         -- 1-bit input: Load IDELAY_VALUE input                                 
        LDPIPEEN    => '1',         -- 1-bit input: Enable PIPELINE register to load data input                
        REGRST      => RST          -- 1-bit input: Active-high reset tap-delay input                          
    );

end behavioral;