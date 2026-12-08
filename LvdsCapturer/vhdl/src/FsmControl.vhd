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

entity FsmControl is

    Generic
    (
        P : integer := 4;
        S : integer := 4
    );
    Port 
    ( 
        PATTERN      : in  STD_LOGIC_VECTOR(P*S - 1 downto 0);
        RESET        : in  STD_LOGIC;
        FPGA_CLK     : in  STD_LOGIC;
        IDATAIN      : in  std_logic_data(P - 1 downto 0);
        IDELAY_RDY   : in  STD_LOGIC;
        CNTVALUEOUT  : in  std_logic_matrix(P - 1 downto 0);
        CE           : out STD_LOGIC_VECTOR(P - 1 downto 0); -- 1-bit input: Active high enable increment/decrement input
        INC          : out STD_LOGIC_VECTOR(P - 1 downto 0); -- 1-bit input: Increment / Decrement tap delay input

        BITSLIP      : out  STD_LOGIC_VECTOR(P - 1 downto 0); -- 1-bit input: Active high enable increment/decrement input
        PATTERN_SEL  : out STD_LOGIC_VECTOR(1 downto 0);
        
        CALIBRATION_DONE : out  STD_LOGIC;
        Q :  out STD_LOGIC_VECTOR(P*S - 1 downto 0) -- P*S-1 bits parallel
    );

end FsmControl;

architecture behavioral of FsmControl is

    constant TEST_PATTERN : std_logic_vector(1 downto 0) := "10";
    constant TAP_WAIT_CYCLES  : integer := 4;
    constant STB_WAIT_CYCLES  : integer := 32;

    signal eye_start, bitslip_start, checkpattern_start : STD_LOGIC;
    signal eye_done, bitslip_done, checkpattern_done : STD_LOGIC;

    type state_type is (FSM_IDLE, FSM_EYE_CALIBRATION, FSM_BITSLIP_CALIBRATION, FSM_CHECK_PATTERN, FSM_DONE);
    signal current_state, next_state : state_type;
    
    signal cnt_bitslip : std_logic_usigned(P - 1 downto 0);
    signal DATA_PHASE  : std_logic_data(P - 1 downto 0);
    

begin


    FsmEyeCalibration_inst : FsmEyeCalibration
    Generic map
    (
        P => P,
        S => S
    )
    Port map
    ( 
        RESET       => RESET      ,
        IDELAY_RDY  => IDELAY_RDY ,
        START       => eye_start  ,
        FPGA_CLK    => FPGA_CLK   ,
        CNTVALUEOUT => CNTVALUEOUT,
        IDATAIN     => IDATAIN    ,
        CE          => CE         ,
        INC         => INC        ,
        DONE        => eye_done       
    );

    FsmBitSlipCalibration_inst : FsmBitSlipCalibration
    Generic map
    (
        P => P,
        S => S
    )
    Port map
    ( 
        RESET       => RESET      ,
        START       => bitslip_start  ,
        FPGA_CLK    => FPGA_CLK   ,
        IDATAIN     => IDATAIN    ,
        PATTERN     => PATTERN    ,
        BITSLIP     => BITSLIP    ,
        CNT_BITSLIP => cnt_bitslip,
        DONE        => bitslip_done       
    );
    
    GENERATE_LINE_DESKEW : for ii in 0 to P - 1 generate
    begin
        LineDeskew_ints : LineDeskew
        Generic map
        (
            P => P,
            S => S
        )
        Port map 
        ( 
            RESET       => RESET,
            FPGA_CLK    => FPGA_CLK,
            CNT_BITSLIP => cnt_bitslip(ii),
            IDATAIN     => IDATAIN(ii),
            IDATAOUT    => DATA_PHASE(ii)
        );
    end generate GENERATE_LINE_DESKEW;

    FsmCheckPattern_inst : FsmCheckPattern
    Generic map
    (
        P => P,                                             
        S => S
    )
    Port map
    ( 
        RESET    => RESET   ,                                                                                                   
        START    => checkpattern_start   ,                                                                                                   
        FPGA_CLK => FPGA_CLK,         
        IDATAIN  => DATA_PHASE,                                                                                                                                                                                                                                                                    
        DONE     => checkpattern_done,
        Q        => Q                                                                                               
    );

    -- =============================================================================
    -- 1. PROCESO SECUENCIAL (Síncrono)
    -- Cambia de estado con el reloj y gestiona los registros/contadores.
    -- =============================================================================
    process(FPGA_CLK, RESET)
    begin
        if RESET = '1' then
            current_state <= FSM_IDLE;
            eye_start <= '0';
            bitslip_start <= '0';
            checkpattern_start <= '0';
            CALIBRATION_DONE <= '0';
            PATTERN_SEL <= "00";
        elsif rising_edge(FPGA_CLK) then
            current_state <= next_state;
            
            case current_state is
                when FSM_IDLE =>

                when FSM_EYE_CALIBRATION =>
                    eye_start <= '1';
                when FSM_BITSLIP_CALIBRATION =>
                    eye_start <= '0';    
                    bitslip_start <= '1';
                    PATTERN_SEL <= "01";
                when FSM_CHECK_PATTERN =>    
                    bitslip_start <= '0';
                    checkpattern_start <= '1';
                    PATTERN_SEL <= "10";    
                when FSM_DONE =>
                    checkpattern_start <= '0';
                    CALIBRATION_DONE <= '1';
                when others =>
                    null;
            end case;
        end if; 
    end process;


    -- =============================================================================
    -- 2. PROCESO COMBINACIONAL
    -- Calcula puramente el estado siguiente de forma inmediata a los cambios.
    -- =============================================================================
    process(current_state, eye_done, bitslip_done, checkpattern_done)
    begin
        next_state <= current_state; 
        case current_state is
            when FSM_IDLE =>
                next_state <= FSM_EYE_CALIBRATION;

            when FSM_EYE_CALIBRATION =>
                if eye_done = '1' then
                    next_state <= FSM_BITSLIP_CALIBRATION;
                else
                    next_state <= FSM_EYE_CALIBRATION;
                end if;

            when FSM_BITSLIP_CALIBRATION =>
                if bitslip_done = '1' then
                    next_state <= FSM_CHECK_PATTERN;
                else
                    next_state <= FSM_BITSLIP_CALIBRATION;
                end if;
            when FSM_CHECK_PATTERN =>
                if checkpattern_done = '1' then 
                    next_state <= FSM_DONE;
                else
                    next_state <= FSM_CHECK_PATTERN;
                end if;
                    
            when FSM_DONE =>
                next_state <= FSM_DONE;

            when others =>
                next_state <= FSM_IDLE;
        end case;
    end process;


end behavioral;