-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

library tools;
use tools.Hw_LvdsCapturer.all;

entity LineDeskew is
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
end LineDeskew;

architecture behavioral of LineDeskew is
    
    type std_logic_fifo  is array (0 to 7) of std_logic_vector(7 downto 0);
    signal delay_reg  : std_logic_fifo;
    signal delay : integer range 0 to 15;

begin

    process(FPGA_CLK)
        variable temp_delay : std_logic_fifo;
    begin
        if rising_edge(FPGA_CLK) then
            if RESET = '1' then
                delay_reg <= (others => (others => '0'));
            else 
                for i in 0 to 6 loop
                    delay_reg(0)   <= IDATAIN;
                    delay_reg(i+1) <= delay_reg(i);
                end loop;
            end if;
        end if;
    end process;
    
    ModLut_inst : ModLut
    Generic map
    (
        S => S
    )
    Port map
    ( 
        RESET       => RESET,
        FPGA_CLK    => FPGA_CLK,
        ADDR        => CNT_BITSLIP,
        DOUT        => delay
    );

    
--    process(FPGA_CLK)
--    begin
--        if rising_edge(FPGA_CLK) then
--            if RESET = '1' then 
--                delay <= 0;
--            else
--                if S = 2 then
--                    delay <= to_integer('0' & CNT_BITSLIP(3 downto 1));
--                elsif S = 4 then
--                    delay <= to_integer("00" & CNT_BITSLIP(3 downto 2));
--                elsif S = 8 then
--                    delay <= to_integer("000" & CNT_BITSLIP(3 downto 3));
--                else
--                    delay <= 0;
--                end if;
--            end if;
--        end if;
--    end process;

    process(RESET, delay, delay_reg)
    begin
        if RESET = '1' then 
            IDATAOUT <= (others => '0');
        else
            IDATAOUT <= delay_reg(delay);
        end if;
    end process;

end behavioral;