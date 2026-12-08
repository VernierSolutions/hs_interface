-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use ieee.std_logic_misc.all;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
Library UNISIM;
use UNISIM.vcomponents.all;

library tools;
use tools.Hw_LvdsCapturer.all;

entity FsmBitSlipCalibration is

    Generic
    (
        P : integer := 4;
        S : integer := 4
    );
    Port 
    ( 
        PATTERN     : in  STD_LOGIC_VECTOR(P*S - 1 downto 0);
        RESET       : in  STD_LOGIC;
        START       : in  STD_LOGIC;
        FPGA_CLK    : in  STD_LOGIC;
        IDATAIN     : in  std_logic_data(P - 1 downto 0);
        BITSLIP     : out STD_LOGIC_VECTOR(P - 1 downto 0); -- 1-bit input: Active high enable increment/decrement input
        CNT_BITSLIP : out std_logic_usigned(P - 1 downto 0);
        DONE        : out STD_LOGIC
    
        
    );

end FsmBitSlipCalibration;

architecture behavioral of FsmBitSlipCalibration is

    type state_type is (FSM_IDLE, FSM_WAITING, FSM_CALIBRATION, 
                        FSM_WAITING_BITSLIP, FSM_CHECKING_PATTERN, 
                        FSM_NEXT_LINE, FSM_DONE);
                        
    signal current_state, next_state : state_type;

    signal lane            : unsigned(P - 1 downto 0);
    
    type std_logic_local is array (0 to P-1) of std_logic_vector(S - 1 downto 0);
    signal IDATAIN_trunc : std_logic_local;
    
    signal int_lane : integer range 0 to 31;
    
    signal cnt_wait : std_logic_Vector(1 downto 0);
    signal pattern_line : STD_LOGIC_VECTOR(S - 1 downto 0);
    
    signal int_cnt_bitslip : std_logic_usigned(P - 1 downto 0);
    

begin

    CNT_BITSLIP <= int_cnt_bitslip;
    int_lane <= to_integer(lane);
    process(FPGA_CLK) begin
        if rising_edge(FPGA_CLK) then
            pattern_line <= PATTERN((int_lane+1)*s - 1 downto int_lane*s);
        end if;
    end process;

    -- =============================================================================
    -- 1. PROCESO SECUENCIAL (Síncrono)
    -- Cambia de estado con el reloj y gestiona los registros/contadores.
    -- =============================================================================
    process(FPGA_CLK, RESET)
    begin
        if RESET = '1' then
            current_state <= FSM_IDLE;
            BITSLIP  <= (others => '0');
            int_cnt_bitslip <= (others => (others => '0')); 
            cnt_wait <= "00";
            DONE <= '0';
            lane <= (others => '0');
        elsif rising_edge(FPGA_CLK) then
            current_state <= next_state;
            case current_state is
                when FSM_IDLE =>
                    
                when FSM_WAITING =>
                    BITSLIP(int_lane)  <= '0';
                    cnt_wait <= std_logic_vector(unsigned(cnt_wait) + 1);
                when FSM_CALIBRATION =>
                    BITSLIP(int_lane)  <= '1';
                    cnt_wait <= "00";
                    int_cnt_bitslip(int_lane) <= int_cnt_bitslip(int_lane) + 1;
                    
                when FSM_WAITING_BITSLIP =>
                    BITSLIP(int_lane)  <= '0';
                    cnt_wait <= std_logic_vector(unsigned(cnt_wait) + 1);
                    IDATAIN_trunc(int_lane) <= IDATAIN(int_lane)(7 downto 7-(S-1));
                when FSM_CHECKING_PATTERN =>
                    cnt_wait <= "00";
                    if IDATAIN_trunc(int_lane) /= pattern_line then

                    end if;

                when FSM_NEXT_LINE =>
                    if lane < P - 1 then
                        lane <= lane + 1;
                    end if;
                when FSM_DONE =>
                    DONE <= '1';
                when others =>
                    null;
            end case;
        end if; 
    end process;

    -- BITSLIP(int_lane) <= '1' when current_state = FSM_CALIBRATION else '0'; 
    -- =============================================================================
    -- 2. PROCESO COMBINACIONAL
    -- Calcula puramente el estado siguiente de forma inmediata a los cambios.
    -- =============================================================================
    process(current_state, lane, START, IDATAIN, int_lane, pattern_line, cnt_wait)
    begin
        next_state <= current_state; 
        case current_state is
            when FSM_IDLE =>
                next_state <= FSM_WAITING;
            when FSM_WAITING =>
                if START = '1' and cnt_wait = "11" then
                    next_state <= FSM_CALIBRATION;
                else
                    next_state <= FSM_WAITING;
                end if;

            when FSM_CALIBRATION =>
                next_state <= FSM_WAITING_BITSLIP;
            
            when FSM_WAITING_BITSLIP =>
                if cnt_wait = "11" then
                    next_state <= FSM_CHECKING_PATTERN;
                else
                    next_state <= FSM_WAITING_BITSLIP;
                end if;
                
            when FSM_CHECKING_PATTERN =>
                if IDATAIN_trunc(int_lane) /= pattern_line then -- or mod_bitslip = '1' then
                    next_state <= FSM_CALIBRATION;    
                else
                    next_state <= FSM_NEXT_LINE;
                end if;

            when FSM_NEXT_LINE =>
                if lane < P - 1 then
                    next_state <= FSM_WAITING;
                else
                    next_state <= FSM_DONE;
                end if;

            when FSM_DONE =>
                next_state <= FSM_DONE;

            when others =>
                next_state <= FSM_IDLE;
        end case;
    end process;


end behavioral;