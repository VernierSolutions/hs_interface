open_project /home/lvsystem/Escritorio/Tools/Xilinx/LvdsCapturer/LvdsCapturer.xpr
update_compile_order -fileset sources_1
launch_runs synth_1 -jobs 2

xsim LvdsCapturer.sim/TB_LvdsCapturer/behav/xsim/tb_LvdsCapturer_behav -tclbatch sim.tcl

3 - I use to implement 3 buffer: from DDR (micro) to UltraRAM then to AXI Bram using AXI Buses. If it's indeed, then distribute those value from BRAM to local distributed RAMS ç
For comunication between micro and PL, if there are control signals, then use a one bit GPIO, or the use of exceptions. 

5 - In VHDL, Pipelining and segmentation of registers in control signals to avoid fan out. In .xdc
Use of set_multicicle_path to relax the syntethyzer. Use of set max andmin delay for setuo (max) and hold(min),
false paths for CDC, and declare the clocks
