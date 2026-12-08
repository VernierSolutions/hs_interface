-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
Library UNISIM;
use UNISIM.vcomponents.all;

entity ISERDES2_MasterSlave is
	Generic
	(
	    DATA_RATE   : string  := "DDR";
	    DATA_WIDTH  : integer := 4;
	    IOBDELAY    : string  := "BOTH";
	    SERDES_MODE : string  := "MASTER"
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
	    IDATAOUT  : OUT STD_LOGIC_VECTOR(15 downto 0)
	);
end ISERDES2_MasterSlave;

architecture behavioral of ISERDES2_MasterSlave is

    signal SHIFTIN1  : STD_LOGIC; -- SHIFTIN1 : 1-bit (each) input : Data width expansion output ports
    signal SHIFTIN2  : STD_LOGIC; -- SHIFTIN2 : 1-bit (each) input : Data width expansion output ports
    signal SHIFTOUT1 : STD_LOGIC; -- SHIFTOUT1: 1-bit (each) output: Data width expansion output ports
    signal SHIFTOUT2 : STD_LOGIC; -- SHIFTOUT2: 1-bit (each) output: Data width expansion output ports

	signal Q1,  Q2,  Q3,  Q4  : STD_LOGIC;
	signal Q5,  Q6,  Q7,  Q8  : STD_LOGIC;
	signal Q9,  Q10, Q11, Q12 : STD_LOGIC;
	signal Q13, Q14, Q15, Q16 : STD_LOGIC;
	signal Q : STD_LOGIC_VECTOR(7 downto 0);

begin

    Q <= Q16 & Q15 & Q14 & Q13 & Q12 & Q11 & Q10 & Q9 & Q8 & Q7 & Q6 & Q5 & Q4 & Q3 & Q2 & Q1;
	IDATAOUT <= Q;

	------------------------------------------------------------------------------------------
	--									MASTER ISERDES 										--
	------------------------------------------------------------------------------------------
	ISERDESE2_IsMaster : ISERDESE2
	generic map 
	(
		DATA_RATE         => DATA_RATE,   -- DDR, SDR
		DATA_WIDTH        => DATA_WIDTH,  -- Parallel data width (2-8,10,14)
		DYN_CLKDIV_INV_EN => "FALSE",     -- Enable DYNCLKDIVINVSEL inversion (FALSE, TRUE)
		DYN_CLK_INV_EN    => "FALSE",     -- Enable DYNCLKINVSEL inversion (FALSE, TRUE)

		-- INIT_Q1 - INIT_Q4: Initial value on the Q outputs (0/1)
		INIT_Q1 => '0',
		INIT_Q2 => '0',
		INIT_Q3 => '0',
		INIT_Q4 => '0',
		INTERFACE_TYPE => "NETWORKING", -- MEMORY, MEMORY_DDR3, MEMORY_QDR, NETWORKING, OVERSAMPLE
		IOBDELAY       => IOBDELAY,     -- NONE, BOTH, IBUF, IFD
		NUM_CE         => 2,            -- Number of clock enables (1,2)
		OFB_USED       => "FALSE",      -- Select OFB path (FALSE, TRUE)
		SERDES_MODE    => "MASTER",     -- MASTER, SLAVE

		-- SRVAL_Q1 - SRVAL_Q4: Q output values when RST is used (0/1)
		SRVAL_Q1 => '0',
		SRVAL_Q2 => '0',
		SRVAL_Q3 => '0',
		SRVAL_Q4 => '0'
	)
	port map 
	(
		-- 1-bit output: Combinatorial output. Q1 - Q8: 1-bit (each) output: Registered data outputs
		O => open, 
		Q1 => Q9 ,
		Q2 => Q10,
		Q3 => Q11,
		Q4 => Q12,
		Q5 => Q13,
		Q6 => Q14,
		Q7 => Q15,
		Q8 => Q16,

		-- SHIFTOUT1, SHIFTOUT2: 1-bit (each) output: Data width expansion output ports
		SHIFTOUT1 => SHIFTIN1,
		SHIFTOUT2 => SHIFTIN2,

		-- 1-bit input: The BITSLIP pin performs a Bitslip operation synchronous to
		-- CLKDIV when asserted (active High). Subsequently, the data seen on the
		-- Q1 to Q8 output ports will shift, as in a barrel-shifter operation, one
		-- position every time Bitslip is invoked (DDR operation is different from
		-- SDR).
		BITSLIP => BITSLIP, 

		-- CE1, CE2: 1-bit (each) input: Data register clock enable inputs
		CE1 => '1',
		CE2 => '1',
		CLKDIVP => '0', -- 1-bit input: TBD

		-- Clocks: 1-bit (each) input: ISERDESE2 clock input ports
		CLK    => CLK,    -- 1-bit input: High-speed clock
		CLKB   => CLKB,   -- 1-bit input: High-speed secondary clock
		CLKDIV => CLKDIV, -- 1-bit input: Divided clock
		OCLK   => '0',   -- 1-bit input: High speed output clock used when INTERFACE_TYPE="MEMORY"

		-- Dynamic Clock Inversions: 1-bit (each) input: Dynamic clock inversion pins to switch clock polarity
		DYNCLKDIVSEL => '0', -- 1-bit input: Dynamic CLKDIV inversion
		DYNCLKSEL    => '0',    -- 1-bit input: Dynamic CLK/CLKB inversion

		-- Input Data: 1-bit (each) input: ISERDESE2 data input ports
		D     => D,     -- 1-bit input: Data input
		DDLY  => DDLY,  -- 1-bit input: Serial data from IDELAYE2
		OFB   => '0',   -- 1-bit input: Data feedback from OSERDESE2
		OCLKB => '0', -- 1-bit input: High speed negative edge output clock
		RST   => RST,   -- 1-bit input: Active high asynchronous reset

		-- SHIFTIN1, SHIFTIN2: 1-bit (each) input: Data width expansion input ports
		SHIFTIN1 => '0',
		SHIFTIN2 => '0'
	);
	-- End of ISERDESE2_Master instantiation

	------------------------------------------------------------------------------------------
	--									MASTER ISERDES 										--
	------------------------------------------------------------------------------------------
	ISERDESE2_IsSlave : ISERDESE2
	generic map 
	(
		DATA_RATE         => DATA_RATE,   -- DDR, SDR
		DATA_WIDTH        => DATA_WIDTH,  -- Parallel data width (2-8,10,14)
		DYN_CLKDIV_INV_EN => "FALSE",     -- Enable DYNCLKDIVINVSEL inversion (FALSE, TRUE)
		DYN_CLK_INV_EN    => "FALSE",     -- Enable DYNCLKINVSEL inversion (FALSE, TRUE)

		-- INIT_Q1 - INIT_Q4: Initial value on the Q outputs (0/1)
		INIT_Q1 => '0',
		INIT_Q2 => '0',
		INIT_Q3 => '0',
		INIT_Q4 => '0',
		INTERFACE_TYPE => "NETWORKING", -- MEMORY, MEMORY_DDR3, MEMORY_QDR, NETWORKING, OVERSAMPLE
		IOBDELAY       => IOBDELAY,     -- NONE, BOTH, IBUF, IFD
		NUM_CE         => 2,            -- Number of clock enables (1,2)
		OFB_USED       => "FALSE",      -- Select OFB path (FALSE, TRUE)
		SERDES_MODE    => "SLAVE",      -- MASTER, SLAVE

		-- SRVAL_Q1 - SRVAL_Q4: Q output values when RST is used (0/1)
		SRVAL_Q1 => '0',
		SRVAL_Q2 => '0',
		SRVAL_Q3 => '0',
		SRVAL_Q4 => '0'
	)
	port map 
	(
		-- 1-bit output: Combinatorial output. Q1 - Q8: 1-bit (each) output: Registered data outputs
		O => open, 
		Q1 => Q1,
		Q2 => Q2,
		Q3 => Q3,
		Q4 => Q4,
		Q5 => Q5,
		Q6 => Q6,
		Q7 => Q7,
		Q8 => Q8,

		-- SHIFTOUT1, SHIFTOUT2: 1-bit (each) output: Data width expansion output ports
		SHIFTOUT1 => open,
		SHIFTOUT2 => open,

		-- 1-bit input: The BITSLIP pin performs a Bitslip operation synchronous to
		-- CLKDIV when asserted (active High). Subsequently, the data seen on the
		-- Q1 to Q8 output ports will shift, as in a barrel-shifter operation, one
		-- position every time Bitslip is invoked (DDR operation is different from
		-- SDR).
		BITSLIP => BITSLIP, 

		-- CE1, CE2: 1-bit (each) input: Data register clock enable inputs
		CE1 => '1',
		CE2 => '1',
		CLKDIVP => '0', -- 1-bit input: TBD

		-- Clocks: 1-bit (each) input: ISERDESE2 clock input ports
		CLK    => CLK,    -- 1-bit input: High-speed clock
		CLKB   => CLKB,   -- 1-bit input: High-speed secondary clock
		CLKDIV => CLKDIV, -- 1-bit input: Divided clock
		OCLK   => '0',   -- 1-bit input: High speed output clock used when INTERFACE_TYPE="MEMORY"

		-- Dynamic Clock Inversions: 1-bit (each) input: Dynamic clock inversion pins to switch clock polarity
		DYNCLKDIVSEL => '0', -- 1-bit input: Dynamic CLKDIV inversion
		DYNCLKSEL    => '0',    -- 1-bit input: Dynamic CLK/CLKB inversion

		-- Input Data: 1-bit (each) input: ISERDESE2 data input ports
		D     => D,     -- 1-bit input: Data input
		DDLY  => DDLY,  -- 1-bit input: Serial data from IDELAYE2
		OFB   => '0',   -- 1-bit input: Data feedback from OSERDESE2
		OCLKB => '0', -- 1-bit input: High speed negative edge output clock
		RST   => RST,   -- 1-bit input: Active high asynchronous reset

		-- SHIFTIN1, SHIFTIN2: 1-bit (each) input: Data width expansion input ports
		SHIFTIN1 => SHIFTIN1,
		SHIFTIN2 => SHIFTIN2
	);
	-- End of ISERDESE2_inst instantiation

end behavioral;