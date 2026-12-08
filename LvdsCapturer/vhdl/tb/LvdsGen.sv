`timescale 1ns / 1ps

module LvdsGen
#(
    parameter real  CLK_SEMI_PERIOD = 5.0,
    parameter int   CYCLE_INIT = 0,
    parameter int   S = 4,
    parameter int   P = 4
    // parameter logic[P-1:0][S-1:0] PATTERN = { (P){2'b10} },
    // parameter real PHASES [P-1:0] = '{default: 0.0}
)
(
    input     real PHASES[P-1:0],          
    input     logic        clk,
    input     logic[1:0]   pattern_sel,
    output    logic        fclk,
    output    logic[P-1:0] out,
    output    logic[P*S-1:0]out_PATTERN
);

    logic [P-1:0][S-1:0] eye_pattern  = gen_pattern_eye();
    logic [P-1:0][S-1:0] bs_pattern   = gen_pattern_bs();
    logic [P-1:0][S-1:0] ramp_pattern;
    logic [P*S-1:0] ramp_flat = '1;
    logic[P-1:0][S-1:0] PATTERN;

    // Función para el Patrón 1 (1010...)
    function automatic logic [P-1:0][S-1:0] gen_pattern_eye();
        for (int i = 0; i < P; i++) begin
            for (int j = 0; j < S; j++) begin
                gen_pattern_eye[i][j] = (j % 2 == 1); // Alterna 1 y 0
            end
        end
    endfunction

    // Función para el Patrón 2 (1100...)
    function automatic logic [P-1:0][S-1:0] gen_pattern_bs();
        for (int i = 0; i < P; i++) begin
            gen_pattern_bs[i][S-1] = 1;
            gen_pattern_bs[i][S-2] = 1;
            for (int j = 0; j < S-2; j++) begin
                // gen_pattern_bs[i][j] = ((j % 4) >= 2); // Agrupa de dos en dos (1100)
                gen_pattern_bs[i][j] = 0; // Agrupa de dos en dos (1100)
            end
        end
    endfunction

    logic [P-1:0] out_no_delay;

    logic [$clog2(S)-1:0] count_S;   
    logic [$clog2(S):0]   count_FCLK;
    int unsigned j;

    real DELAYS [P-1:0] = '{default: 0.0}; // Inicialización de seguridad
    logic FCLK;
    assign fclk = ~count_FCLK[$clog2(S)];
    initial begin

        j = 0;
        if (CYCLE_INIT == 0)begin
            count_S = '1;
            count_FCLK = '1;
        end else begin
            count_S = CYCLE_INIT - 1;
            count_FCLK = CYCLE_INIT - 1;
        end

        foreach (DELAYS[k]) DELAYS[k] = 0.0;

        foreach (PHASES[i]) begin
            DELAYS[i] = (PHASES[i] / 360.0) * (CLK_SEMI_PERIOD);
        end
        
        // Opcional: Verificar en la consola que los cálculos son correctos
        $display("[LVDS] Retardos calculados para cada línea: %p", DELAYS);

        // ramp_pattern = '1;

    end

    always_ff @(count_S) begin
        if (count_S == 0) begin
            ramp_flat = ramp_flat + 1;
        end
    end

    assign ramp_pattern = (P*S)'(ramp_flat);
    always_ff @(pattern_sel, eye_pattern, bs_pattern, ramp_pattern) begin
        if (pattern_sel == 0) begin
            PATTERN = eye_pattern;
        end
        if (pattern_sel == 1) begin
            PATTERN = bs_pattern;
        end
        if (pattern_sel == 2) begin
            PATTERN = ramp_pattern;
            
        end
    end

    always_comb begin
        out_PATTERN = {>>{PATTERN}};
    end

    always @(clk) begin
        if (count_S < S - 1) begin
            count_S = count_S + 1;
        end else begin
            count_S = 0;
        end

        if (count_FCLK < 2*S - 1) begin
            count_FCLK = count_FCLK + 1;
        end else begin
            count_FCLK = 0;
        end
    end

    always_ff @(count_S, PATTERN) begin
        foreach (PATTERN[i]) begin
            out_no_delay[i] = PATTERN[i][S - 1 - count_S]; 
        end
    end

    generate
        genvar i;
        for (i = 0; i < P; i++) begin : gen_delays
            always @(out_no_delay[i]) begin
                // Jitter aleatorio de por ejemplo ±50ps (ajusta según tu unidad de tiempo)
                automatic real jitter = $urandom_range(0, 100) / 1000.0 - 0.05; 
                #(0.2 + DELAYS[i] + jitter) out[i] = out_no_delay[i];
                // #(DELAYS[i]) out[i] = out_no_delay[i];
            end
        end
    endgenerate





endmodule