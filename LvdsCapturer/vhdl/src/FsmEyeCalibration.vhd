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

entity FsmEyeCalibration is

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

end FsmEyeCalibration;

architecture behavioral of FsmEyeCalibration is

    -- constant TEST_PATTERN : std_logic_vector(1 downto 0) := "10";
    constant TAP_WAIT_CYCLES  : integer := 32;
    constant STB_WAIT_CYCLES  : integer := 128;

    type state_type is (FSM_IDLE, FSM_WAITING, FSM_CALIBRATION, FSM_WAITING_TAP, 
                        FSM_CHECKING_STABILITY, FSM_CHECK_EYE, FSM_SET_DELAY, 
                        FSM_NEXT_LINE, FSM_DONE);
                        
    signal past_state, current_state, next_state : state_type;

    signal lane            : unsigned(P - 1 downto 0);
    signal cnt_wait        : unsigned(9 downto 0);
    
    type std_logic_local is array (0 to P-1) of std_logic_vector(S - 1 downto 0);
    signal IDATAIN_trunc : std_logic_local;
    signal IDATAIN_trunc_reg0 : std_logic_vector(S - 1 downto 0);
    
    type unsigned_array is array (0 to P-1) of unsigned(4 downto 0);
    signal cnt_stable       : unsigned(4 downto 0);
    signal max_cnt_stable   : unsigned_array;
    signal tap_end : unsigned_array;
    signal tdelay   : std_logic_Vector(4 downto 0);
    signal int_lane : integer range 0 to 31;

begin

    int_lane <= to_integer(lane);
    
    -- =============================================================================
    -- 1. PROCESO SECUENCIAL (Síncrono)
    -- Cambia de estado con el reloj y gestiona los registros/contadores.
    -- =============================================================================
    process(FPGA_CLK, RESET)
    begin
        if RESET = '1' then
            current_state <= FSM_IDLE;
            DONE    <= '0';
            lane          <= (others => '0');
            cnt_wait      <= (others => '0');
            CE            <= (others => '0');
            INC           <= (others => '0');
            cnt_stable    <= "00001";
        elsif rising_edge(FPGA_CLK) then
            current_state <= next_state;
            IDATAIN_trunc_reg0 <= IDATAIN_trunc(int_lane); 
            
            case current_state is
                when FSM_IDLE =>
                    
                when FSM_WAITING =>
                    CE(int_lane)  <= '0';
                    INC(int_lane) <= '0';
                    cnt_stable    <= "00001";
                    max_cnt_stable(int_lane) <= (others => '0');
                    
                when FSM_CALIBRATION =>
                    cnt_wait <= (others => '0');
                    CE(int_lane) <= '1';
                    INC(int_lane) <= '1';

                when FSM_WAITING_TAP =>
                    CE(int_lane) <= '0';
                    INC(int_lane) <= '0';
                    if cnt_stable > max_cnt_stable(int_lane) then
                        max_cnt_stable(int_lane) <= cnt_stable;
                        tap_end(int_lane) <= unsigned(CNTVALUEOUT(int_lane));
                    end if;
                    if cnt_wait < TAP_WAIT_CYCLES - 1 then
                        cnt_wait <= cnt_wait + 1;
                    end if;

                when FSM_CHECKING_STABILITY =>
                    IDATAIN_trunc(int_lane) <= IDATAIN(int_lane)(7 downto 7-(S-1));
                    if cnt_wait < STB_WAIT_CYCLES - 1 then
                        cnt_wait <= cnt_wait + 1;
                    end if;
                    
                    if IDATAIN_trunc(int_lane) /= IDATAIN_trunc_reg0 then
                        cnt_stable <= "00001";
                    end if;
                    
                when FSM_CHECK_EYE =>
                    if IDATAIN_trunc(int_lane) = IDATAIN_trunc_reg0 then
                        cnt_stable <= cnt_stable + 1;
                    end if;
                    
                    if unsigned(CNTVALUEOUT(int_lane)) = 31 then
                        tdelay <= std_logic_vector(tap_end(int_lane) - ('0' & max_cnt_stable(int_lane)(4 downto 1)));
                    end if;
                    
                when FSM_SET_DELAY =>
                    if unsigned(CNTVALUEOUT(int_lane)) > unsigned(tdelay(4 downto 0)) then
                        CE(int_lane)  <= '1';
                        INC(int_lane) <= '0'; 
                    else
                        CE(int_lane)  <= '0';
                        INC(int_lane) <= '0'; 
                    end if; 

                when FSM_NEXT_LINE =>
                    CE(int_lane)  <= '0';
                    INC(int_lane) <= '0';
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


    -- =============================================================================
    -- 2. PROCESO COMBINACIONAL
    -- Calcula puramente el estado siguiente de forma inmediata a los cambios.
    -- =============================================================================
    process(current_state, IDELAY_RDY, START, lane, 
            IDATAIN_trunc, IDATAIN_trunc_reg0,
            cnt_wait, CNTVALUEOUT, tdelay, int_lane)
    begin
        next_state <= current_state; 
        case current_state is
            when FSM_IDLE =>
                next_state <= FSM_WAITING;

            when FSM_WAITING =>
                if IDELAY_RDY = '1' and START = '1' then
                    next_state <= FSM_CALIBRATION;
                else
                    next_state <= FSM_WAITING;
                end if;

            when FSM_CALIBRATION =>
                next_state <= FSM_WAITING_TAP;

            when FSM_WAITING_TAP =>
                if cnt_wait = TAP_WAIT_CYCLES - 1 then
                    next_state <= FSM_CHECKING_STABILITY;
                else
                    next_state <= FSM_WAITING_TAP;
                end if;
                
            when FSM_CHECKING_STABILITY =>
                if IDATAIN_trunc(int_lane) /= IDATAIN_trunc_reg0 then
                    if unsigned(CNTVALUEOUT(int_lane)) < 31 then
                        next_state <= FSM_CALIBRATION;
                    else
                        next_state <= FSM_CHECK_EYE;
                    end if;
                else
                    if cnt_wait = STB_WAIT_CYCLES - 1 then
                        next_state <= FSM_CHECK_EYE;
                    else
                        next_state <= FSM_CHECKING_STABILITY;
                    end if;
                end if;

            when FSM_CHECK_EYE =>
                if unsigned(CNTVALUEOUT(int_lane)) < 31 then
                    next_state <= FSM_CALIBRATION;
                else
                    next_state <= FSM_SET_DELAY;
                end if;

            when FSM_SET_DELAY =>
                if unsigned(CNTVALUEOUT(int_lane)) > unsigned(tdelay(4 downto 0)) then
                    next_state <= FSM_SET_DELAY;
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