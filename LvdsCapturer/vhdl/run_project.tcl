open_project /home/lvsystem/Escritorio/Tools/Xilinx/LvdsCapturer/LvdsCapturer.xpr
update_compile_order -fileset sources_1
launch_runs synth_1 -jobs 2

xsim LvdsCapturer.sim/TB_LvdsCapturer/behav/xsim/tb_LvdsCapturer_behav -tclbatch sim.tcl
