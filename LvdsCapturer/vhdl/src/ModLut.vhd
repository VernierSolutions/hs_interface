-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

library tools;
use tools.Hw_LvdsCapturer.all;

entity ModLut is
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
end ModLut;

architecture behavioral of ModLut is
    
    
    type lut_array is array (0 to 15) of integer range 0 to 15;

    function init_lut return lut_array is
        variable temp_lut : lut_array;
    begin
        for i in 0 to 15 loop
            temp_lut(i) := i/S; 
        end loop;
        return temp_lut;
    end function;

    constant mod_lut : lut_array := init_lut;

begin

    process(FPGA_CLK)
    begin
        if rising_edge(FPGA_CLK) then
            if RESET = '1' then
                DOUT <= 0;
            else
                DOUT <= mod_lut(to_integer(ADDR));
            end if;
        end if;
    end process;

end behavioral;