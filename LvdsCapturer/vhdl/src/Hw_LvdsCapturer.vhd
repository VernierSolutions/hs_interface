library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

package Hw_LvdsCapturer is


    type std_logic_matrix  is array (integer range <>) of std_logic_vector(4 downto 0);
    type std_logic_data    is array (integer range <>) of std_logic_vector(7 downto 0);
    type std_logic_usigned is array (integer range <>) of unsigned(3 downto 0);

    component FsmControl is
    Generic
    (
        P : integer := 4;
        S : integer := 4
    );
    Port 
    ( 
        RESET        : in  STD_LOGIC;
        FPGA_CLK     : in  STD_LOGIC;
        PATTERN      : in  STD_LOGIC_VECTOR(P*S - 1 downto 0);
        IDELAY_RDY   : in  STD_LOGIC;
        IDATAIN      : in  std_logic_data(P - 1 downto 0);
        CNTVALUEOUT  : in  std_logic_matrix(P - 1 downto 0);
        CE           : out STD_LOGIC_VECTOR(P - 1 downto 0); -- 1-bit input: Active high enable increment/decrement input
        INC          : out STD_LOGIC_VECTOR(P - 1 downto 0); -- 1-bit input: Increment / Decrement tap delay input

        BITSLIP      : out STD_LOGIC_VECTOR(P - 1 downto 0); -- 1-bit input: For BitSlip (Bit word alignment)

        PATTERN_SEL : out STD_LOGIC_VECTOR(1 downto 0);
        CALIBRATION_DONE  : out STD_LOGIC ;
        
        Q  : out STD_LOGIC_VECTOR(P*S - 1 downto 0) -- P*S-1 bits parallel
    );
    end component;

    component FsmEyeCalibration
    Generic
    (
        P : integer := 4;
        S : integer := 4
    );
    Port 
    ( 
        RESET       : in  STD_LOGIC;
        IDELAY_RDY  : in  STD_LOGIC;
        START       : in  STD_LOGIC;
        FPGA_CLK    : in  STD_LOGIC;
        CNTVALUEOUT : in  std_logic_matrix(P - 1 downto 0);
        IDATAIN     : in  std_logic_data(P - 1 downto 0);
        CE          : out STD_LOGIC_VECTOR(P - 1 downto 0); -- 1-bit input: Active high enable increment/decrement input
        INC         : out STD_LOGIC_VECTOR(P - 1 downto 0); -- 1-bit input: Increment / Decrement tap delay input
        DONE        : out STD_LOGIC
    
    );
    end component;

    component FsmBitSlipCalibration
    Generic
    (
        P : integer := 4;
        S : integer := 4
    );
    Port 
    ( 
        RESET       : in  STD_LOGIC;
        START       : in  STD_LOGIC;
        FPGA_CLK    : in  STD_LOGIC;
        PATTERN     : in  STD_LOGIC_VECTOR(P*S - 1 downto 0);
        IDATAIN     : in  std_logic_data(P - 1 downto 0);
        BITSLIP     : out STD_LOGIC_VECTOR(P - 1 downto 0); -- 1-bit input: Active high enable increment/decrement input
        CNT_BITSLIP : out std_logic_usigned(P - 1 downto 0);
        DONE        : out STD_LOGIC
    );
    end component;

    component FsmCheckPattern
    Generic
    (
        P : integer := 4;
        S : integer := 4
    );
    Port 
    ( 
        RESET       : in  STD_LOGIC;
        START       : in  STD_LOGIC;
        FPGA_CLK    : in  STD_LOGIC;
        IDATAIN     : in  std_logic_data(P - 1 downto 0);
        DONE        : out STD_LOGIC;
        Q           : out  STD_LOGIC_VECTOR(P*S - 1 downto 0)
    
        
    );
    end component;
    
    component LineDeskew
    Generic
    (
        P : integer := 4;
        S : integer := 4
    );
    Port 
    ( 
        RESET       : in  STD_LOGIC;
        FPGA_CLK    : in  STD_LOGIC;
        CNT_BITSLIP : in  unsigned(3 downto 0);
        IDATAIN     : in  std_logic_vector(7 downto 0);
        IDATAOUT    : out std_logic_vector(7 downto 0)
    );

    end component;
    
    component ModLut is
    Generic
    (
        S : integer := 4
    );
    Port 
    ( 
        RESET       : in  std_logic;
        FPGA_CLK    : in  std_logic;
        ADDR        : in  unsigned(3 downto 0);
        DOUT        : out integer range 0 to 15
    );
    end component;


    component IDELAYE2_wrapper is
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
    end component;

    component ISERDES2_Master is
    Generic
    (
        DATA_RATE   : string  := "DDR";
        DATA_WIDTH  : integer := 4;
        IOBDELAY    : string  := "BOTH"
    );
    Port 
    (
        RST       : IN  STD_LOGIC;
        CLK       : IN  STD_LOGIC; -- 1-bit input: High-speed clock
        CLKB      : IN  STD_LOGIC; -- 1-bit input: High-speed secondary clock
        CLKDIV    : IN  STD_LOGIC; -- 1-bit input: Divided clock
        D         : IN  STD_LOGIC; -- 1-bit input: Data input
        DDLY      : IN  STD_LOGIC; -- 1-bit input: Serial data from IDELAYE2
        BITSLIP   : IN  STD_LOGIC;
        IDATAOUT  : OUT STD_LOGIC_VECTOR(7 downto 0)
    );
    end component;
    
    component ISERDES2_MasterSlave is
    Generic
    (
        DATA_RATE   : string  := "DDR";
        DATA_WIDTH  : integer := 4;
        IOBDELAY    : string  := "BOTH"
    );
    Port 
    (
        RST       : IN  STD_LOGIC;
        CLK       : IN  STD_LOGIC; -- 1-bit input: High-speed clock
        CLKB      : IN  STD_LOGIC; -- 1-bit input: High-speed secondary clock
        CLKDIV    : IN  STD_LOGIC; -- 1-bit input: Divided clock
        D         : IN  STD_LOGIC; -- 1-bit input: Data input
        DDLY      : IN  STD_LOGIC; -- 1-bit input: Serial data from IDELAYE2
        BITSLIP   : IN  STD_LOGIC;
        IDATAOUT  : OUT STD_LOGIC_VECTOR(7 downto 0)
    );
    end component;

    component IDELAYE2_ISERDES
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
    end component;

end package Hw_LvdsCapturer;