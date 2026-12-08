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

entity FsmCheckPattern is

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

end FsmCheckPattern;

architecture behavioral of FsmCheckPattern is

    type state_type is (FSM_IDLE, FSM_WAITING_CROSS, FSM_CHECKING_PATTERN, FSM_DONE, FSM_ERROR);
    signal current_state, next_state : state_type;
    

    constant MAX_POSITIVE : STD_LOGIC_VECTOR(P*S-1 downto 0) := ('0', others => '1');
    constant MAX_NEGATIVE : STD_LOGIC_VECTOR(P*S-1 downto 0) := ('1', others => '0');
    constant Q_ONE        : STD_LOGIC_VECTOR(P*S-1 downto 0) := (0 => '1', others => '0');
    
    signal   Q_int     : STD_LOGIC_VECTOR(P*S - 1 downto 0);
    signal   Q_reg     : STD_LOGIC_VECTOR(P*S - 1 downto 0);
    signal   detected_error : std_logic;

begin

    
    Q <= Q_int;
    process(FPGA_CLK)
        variable temp_Q : std_logic_vector(P*S-1 downto 0);
    begin
        if rising_edge(FPGA_CLK) then
            temp_Q := (others => '0'); 
            for i in 0 to P - 1 loop
                temp_Q((i+1)*S-1 downto i*S) := IDATAIN(i)(7 downto 8-S);
            end loop;
            Q_int <= temp_Q;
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
            DONE <= '0';
        elsif rising_edge(FPGA_CLK) then
            current_state <= next_state;
            Q_reg <= Q_int;
            case current_state is
                when FSM_IDLE =>
                    
                when FSM_WAITING_CROSS =>
                    if std_logic_vector(signed(Q_int) - signed(Q_reg)) = Q_ONE then
                        detected_error <= '0';
                    else
                        detected_error <= '1'; 
                    end if;
                when FSM_CHECKING_PATTERN =>
                    if std_logic_vector(signed(Q_int) - signed(Q_reg)) = Q_ONE then
                        detected_error <= '0';
                    else
                        detected_error <= '1'; 
                    end if;
                    
                when FSM_ERROR =>
                    
                when FSM_DONE =>
                    DONE <= '1';
                when others =>
                    null;
            end case;
        end if; 
    end process;

    -- =============================================================================
    -- 2. PROCESO COMBINACIONAL
    -- Calcula puramente el estado siguiente de forma inmediata a los cambios.
    -- =============================================================================
    process(RESET, current_state, START, Q_int, Q_reg)
    begin
        next_state <= current_state; 
        case current_state is
            when FSM_IDLE =>
                if START = '1' and RESET = '0' then
                    next_state <= FSM_WAITING_CROSS;
                else
                    next_state <= FSM_IDLE;
                end if;

            when FSM_WAITING_CROSS =>
                if (Q_reg = MAX_POSITIVE) and (Q_int = MAX_NEGATIVE) then
                    next_state <= FSM_CHECKING_PATTERN;
                else
                    next_state <= FSM_WAITING_CROSS;
                end if;

            when FSM_CHECKING_PATTERN =>
                if std_logic_vector(signed(Q_int) - signed(Q_reg)) = Q_ONE then
                    if (Q_reg = MAX_POSITIVE) and (Q_int = MAX_NEGATIVE) then
                        next_state <= FSM_DONE;
                    else
                        next_state <= FSM_CHECKING_PATTERN;
                    end if;
                else
                    next_state <= FSM_ERROR;
                end if;

            when FSM_ERROR =>
                next_state <= FSM_CHECKING_PATTERN;

            when FSM_DONE =>
                next_state <= FSM_DONE;

            when others =>
                next_state <= FSM_IDLE;
        end case;
    end process;


end behavioral;