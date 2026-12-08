-- MMCME4_BASE: Base Mixed Mode Clock Manager (MMCM)
-- UltraScale
-- Xilinx HDL Language Template, version 2026.1

library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.std_logic_arith;

package mcmm_utils is
    function clog2    (x : positive)       return integer;
    function div      (a : real; b : real) return real;
    
end package mcmm_utils;

package body mcmm_utils is
	-----------------------------------------------------------------
    function clog2 (x : positive) return integer is
        variable i : integer := 0;
    begin
        while (2**i < x) loop
            i := i + 1;
        end loop;
        return i;
    end function;
    -----------------------------------------------------------------
    function div (a : real; b : real) return real is
    begin
        return a / b;
    end function;
    -----------------------------------------------------------------

end package body mcmm_utils;

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.mcmm_utils.all;

Library UNISIM;
use UNISIM.vcomponents.all;

entity MCMM4_BASE_wrapper is
	Generic
	(
	    CLKIN1_PERIOD      : real := 5.0e-9;

	    CLKOUT0_PERIOD     : real := 10.0e-9;
	    CLKOUT0_PHASE      : real := 0.0;
	    CLKOUT0_DUTY_CYCLE : real := 0.5;

	    CLKOUT1_PERIOD     : real := 10.0e-9;
	    CLKOUT1_PHASE      : real := 0.0;
	    CLKOUT1_DUTY_CYCLE : real := 0.5;

	    CLKOUT2_PERIOD      : real := 10.0e-9;
	    CLKOUT2_PHASE       : real := 0.0;
	    CLKOUT2_DUTY_CYCLE  : real := 0.5;
	    
	    CLKOUT3_PERIOD      : real := 10.0e-9;
	    CLKOUT3_PHASE       : real := 0.0;
	    CLKOUT3_DUTY_CYCLE  : real := 0.5
	);
	Port 
	(
		RST      : IN  STD_LOGIC; -- 1-bit input : Reset
		PWRDWN   : IN  STD_LOGIC; -- 1-bit input: Power-down
		CLKIN1_p : IN  STD_LOGIC; -- 1-bit input : reference p clock
		CLKIN1_n : IN  STD_LOGIC; -- 1-bit input : reference n clock

		LOCKED   : OUT STD_LOGIC; -- 1-bit output: LOCK
		CLKOUT0  : OUT STD_LOGIC; -- 1-bit output: Output Clock 0
		CLKOUT1  : OUT STD_LOGIC; -- 1-bit output: Output Clock 1
		CLKOUT2  : OUT STD_LOGIC; -- 1-bit output: Output Clock 2
		CLKOUT3  : OUT STD_LOGIC  -- 1-bit output: Output Clock 3
	);
end MCMM4_BASE_wrapper;

architecture behavioral of MCMM4_BASE_wrapper is
	
	constant CLKOUT0_DIVIDE_F_wire    : real := div(CLKOUT0_PERIOD, CLKIN1_PERIOD); -- Divide amount for CLKOUT 0 (1-128)                         
	constant CLKOUT0_PHASE_wire       : real := CLKOUT0_PHASE;      -- Phase offset  for CLKOUT 0 outputs (-360.000-360.000).     
	constant CLKOUT0_DUTY_CYCLE_wire  : real := CLKOUT0_DUTY_CYCLE; -- Duty cycle    for CLKOUT 0 outputs (0.001-0.999).          

	constant CLKOUT1_DIVIDE_F_wire    : integer := integer(div(CLKOUT1_PERIOD, CLKIN1_PERIOD)); -- Divide amount for CLKOUT 1 (1-128)                         
	constant CLKOUT1_PHASE_wire       : real := CLKOUT1_PHASE;      -- Phase offset  for CLKOUT 0 outputs (-360.000-360.000).     
	constant CLKOUT1_DUTY_CYCLE_wire  : real := CLKOUT1_DUTY_CYCLE; -- Duty cycle    for CLKOUT 0 outputs (0.001-0.999).          

	constant CLKOUT2_DIVIDE_F_wire    : integer := integer(div(CLKOUT2_PERIOD, CLKIN1_PERIOD)); -- Divide amount for CLKOUT 2 (1-128)                         
	constant CLKOUT2_PHASE_wire       : real := CLKOUT2_PHASE;      -- Phase offset  for CLKOUT 0 outputs (-360.000-360.000).     
	constant CLKOUT2_DUTY_CYCLE_wire  : real := CLKOUT2_DUTY_CYCLE; -- Duty cycle    for CLKOUT 0 outputs (0.001-0.999).          

	constant CLKOUT3_DIVIDE_F_wire    : integer := integer(div(CLKOUT3_PERIOD, CLKIN1_PERIOD)); -- Divide amount for CLKOUT 3 (1-128)                         
	constant CLKOUT3_PHASE_wire       : real := CLKOUT3_PHASE;      -- Phase offset  for CLKOUT 0 outputs (-360.000-360.000).     
	constant CLKOUT3_DUTY_CYCLE_wire  : real := CLKOUT3_DUTY_CYCLE; -- Duty cycle    for CLKOUT 0 outputs (0.001-0.999).          

    
    signal CLKIN1  : std_logic;
    signal CLKFBIN : std_logic;

    signal CLKFBOUT  : std_logic;
    signal CLKFBOUTB : std_logic;
    
    signal CLKOUT0B : std_logic;
	signal CLKOUT1B : std_logic;
	signal CLKOUT2B : std_logic;
	signal CLKOUT3B : std_logic;
    
	signal CLKOUT4   : std_logic;
	signal CLKOUT5   : std_logic;
	signal CLKOUT6   : std_logic;

begin

    FAST_CLK_IBUFDS_DIFF_OUT : IBUFDS
    generic map 
    (
        DIFF_TERM    => FALSE, -- Differential Termination
        IBUF_LOW_PWR => TRUE,  -- Low power (TRUE) vs. performance (FALSE) setting for referenced I/O standards
        IOSTANDARD   => "DEFAULT"
    )
    port map 
    (
        I  => CLKIN1_p, -- Diff_p buffer input (connect directly to top-level port)
        IB => CLKIN1_n, -- Diff_n buffer input (connect directly to top-level port)
        O  => CLKIN1    -- Buffer output
    );

	MMCME4_BASE_inst : MMCME4_BASE
	generic map 
	(
		-------------------------------------------------------------------------------------------------------
		-- CLKFBOUT_MULT_F: FLOAT, Specifies the amount to multiply all CLKOUT clock outputs if a different
		-- frequency is desired. This number, in combination with the associated CLKOUT#_DIVIDE value 
		-- and DIVCLK_DIVIDE value, will determine the output frequency.
		-------------------------------------------------------------------------------------------------------
		-- CLKOUT0_DIVIDE_F: FLOAT, Specifies the amount to fractional divide the associated CLKOUT clock
		-- output if a different frequency is desired. This number in combination with the 
		-- CLKFBOUT_MULT_F and DIVCLK_DIVIDE values will determine the output frequency.
		-------------------------------------------------------------------------------------------------------
		-- CLKOUT1_DIVIDE: DECIMAL, Specifies the amount by which to divide CLKOUT1 to create a different 

		BANDWIDTH           => "OPTIMIZED", -- Jitter programming
		CLKFBOUT_MULT_F     => 1.0,         -- Multiply value for all CLKOUT
		CLKFBOUT_PHASE      => 0.0,         -- Phase offset in degrees of CLKFB
		CLKIN1_PERIOD       => 0.0,         -- Input clock period in ns to ps resolution (i.e., 33.333 is 30 MHz).
		
		CLKOUT0_DIVIDE_F    => CLKOUT0_DIVIDE_F_wire  , -- Divide amount for CLKOUT 0 (1-128)                         
		CLKOUT0_DUTY_CYCLE  => CLKOUT0_PHASE_wire     , -- Duty cycle    for CLKOUT 0 outputs (0.001-0.999).          
		CLKOUT0_PHASE       => CLKOUT0_DUTY_CYCLE_wire, -- Phase offset  for CLKOUT 0 outputs (-360.000-360.000).     

		CLKOUT1_DIVIDE      => CLKOUT1_DIVIDE_F_wire  , -- Divide amount for CLKOUT 1 (1-128)                         
		CLKOUT1_DUTY_CYCLE  => CLKOUT1_PHASE_wire     , -- Duty cycle    for CLKOUT 1 outputs (0.001-0.999).          
		CLKOUT1_PHASE       => CLKOUT1_DUTY_CYCLE_wire, -- Phase offset  for CLKOUT 1 outputs (-360.000-360.000).     

		CLKOUT2_DIVIDE      => CLKOUT2_DIVIDE_F_wire  , -- Divide amount for CLKOUT 2 (1-128)                         
		CLKOUT2_DUTY_CYCLE  => CLKOUT2_PHASE_wire     , -- Duty cycle    for CLKOUT 2 outputs (0.001-0.999).          
		CLKOUT2_PHASE       => CLKOUT2_DUTY_CYCLE_wire, -- Phase offset  for CLKOUT 2 outputs (-360.000-360.000).     

		CLKOUT3_DIVIDE      => CLKOUT3_DIVIDE_F_wire  , -- Divide amount for CLKOUT 3 (1-128)                         
		CLKOUT3_DUTY_CYCLE  => CLKOUT3_PHASE_wire     , -- Duty cycle    for CLKOUT 3 outputs (0.001-0.999).          
		CLKOUT3_PHASE       => CLKOUT3_DUTY_CYCLE_wire, -- Phase offset  for CLKOUT 3 outputs (-360.000-360.000).     

		CLKOUT4_CASCADE     => "FALSE",     -- 
		CLKOUT4_DIVIDE      => 0,         -- Divide amount for CLKOUT 4 (1-128)                         
		CLKOUT4_DUTY_CYCLE  => 0.0,       -- Duty cycle    for CLKOUT 4 outputs (0.001-0.999).          
		CLKOUT4_PHASE       => 0.0,       -- Phase offset  for CLKOUT 4 outputs (-360.000-360.000).     

		CLKOUT5_DIVIDE      => 0,         -- Divide amount for CLKOUT 5 (1-128)                         
		CLKOUT5_DUTY_CYCLE  => 0.0,       -- Duty cycle    for CLKOUT 5 outputs (0.001-0.999).          
		CLKOUT5_PHASE       => 0.0,       -- Phase offset  for CLKOUT 5 outputs (-360.000-360.000).     

		CLKOUT6_DIVIDE      => 0,         -- Divide amount for CLKOUT 6 (1-128)                         
		CLKOUT6_DUTY_CYCLE  => 0.0,       -- Duty cycle    for CLKOUT 6 outputs (0.001-0.999).          
		CLKOUT6_PHASE       => 0.0,       -- Phase offset  for CLKOUT 6 outputs (-360.000-360.000).     

		DIVCLK_DIVIDE       => 1,           -- Master division value
		IS_CLKFBIN_INVERTED => '0',         -- Optional inversion for CLKFBIN
		IS_CLKIN1_INVERTED  => '0',         -- Optional inversion for CLKIN1
		IS_PWRDWN_INVERTED  => '0',         -- Optional inversion for PWRDWN
		IS_RST_INVERTED     => '0',         -- Optional inversion for RST
		REF_JITTER1         => 0.0,         -- Reference input jitter in UI (0.000-0.999).
		STARTUP_WAIT        => "FALSE"      -- Delays DONE until MMCM is locked
	)
	port map 
	(
		RST       => RST,        -- 1-bit input: Reset
		PWRDWN    => PWRDWN,    -- 1-bit input: Power-down

		CLKFBIN   => CLKFBIN,   -- 1-bit input: Feedback clock pin to the MMCM
		CLKIN1    => CLKIN1,    -- 1-bit input: Primary clock

		CLKFBOUT  => CLKFBOUT,  -- 1-bit output: Feedback clock pin to the MMCM
		CLKFBOUTB => CLKFBOUTB, -- 1-bit output: Inverted CLKFBOUT

		CLKOUT0   => CLKOUT0,   -- 1-bit output: CLKOUT0
		CLKOUT0B  => CLKOUT0B,  -- 1-bit output: Inverted CLKOUT0

		CLKOUT1   => CLKOUT1,   -- 1-bit output: CLKOUT1
		CLKOUT1B  => CLKOUT1B,  -- 1-bit output: Inverted CLKOUT1

		CLKOUT2   => CLKOUT2,   -- 1-bit output: CLKOUT2
		CLKOUT2B  => CLKOUT2B,  -- 1-bit output: Inverted CLKOUT2

		CLKOUT3   => CLKOUT3,   -- 1-bit output: CLKOUT3
		CLKOUT3B  => CLKOUT3B,  -- 1-bit output: Inverted CLKOUT3

		CLKOUT4   => CLKOUT4,   -- 1-bit output: CLKOUT4
		CLKOUT5   => CLKOUT5,   -- 1-bit output: CLKOUT5
		CLKOUT6   => CLKOUT6,   -- 1-bit output: CLKOUT6

		LOCKED    => LOCKED    -- 1-bit output: LOCK
		
	);
	-- End of MMCME4_BASE_inst instantiation
	
	end behavioral;