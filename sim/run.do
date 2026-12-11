# ==========================================

# Default Compile/Run Switches

# ==========================================

set comp_opts ""

set run_opts ""

# ==========================================

# Test Specific Switches

# ==========================================

# Test Specific Switches

# ==========================================

# ==========================================

# Test-Specific Compilation Options

# ==========================================
 
if {$testname == "ddr5_test"} {
 
    # set comp_opts "+define+INJECTING_TIMING_ERROR"

    # set run_opts "+ERR_TO_WARN"
 
 
} elseif {$testname == "ddr5_tFAW_bank_1600_test"} {
    
    set comp_opts "+define+DDR_X8"
 
} elseif {$testname == "ddr5_tFAW_4bank_1600_test"} {
    
    set comp_opts "+define+DDR_X8"

} elseif {$testname == "ddr5_all_cmd_fsm_test"} {
    
   set comp_opts "+define+DDR_X8"

} elseif {$testname == "ddr5_bl16_bc8otf_wap_test"} {
    
   set comp_opts "+define+DDR_X8"

} elseif {$testname == "ddr5_mul_wr_bl16_otf_bc8_test"} {
    
   set comp_opts "+define+DDR_X8"

} elseif {$testname == "ddr5_mul_wr_bl32otf_x4_test"} {
    
   set comp_opts "+define+DDR_X4"

} elseif {$testname == "ddr5_mul_conseq_wr_rd_db_x8_test"} {
 
    set comp_opts "+define+DDR_X8" 
 
} elseif {$testname == "ddr5_test_x8"} {
 
    set comp_opts "+define+DDR_X8"
 
} elseif {$testname == "ddr5_mul_nonconseq_wr_rd_sb_x8_test"} {
 
    set comp_opts "+define+DDR_X8"
 
} elseif {$testname == "ddr5_mul_con_noncon_wr_rd_x8_test"} {
 
    set comp_opts "+define+DDR_X8"
 
} elseif {$testname == "ddr5_conseq_tccd1_test"} {
 
    set comp_opts "+define+DDR_X8"
 
} elseif {$testname == "ddr5_conseq_tccd2_test"} {
 
    set comp_opts "+define+DDR_X8"
 
} elseif {$testname == "ddr5_conseq_tccd3_test"} {
 
    set comp_opts "+define+DDR_X8"
 
} elseif {$testname == "ddr5_conseq_tccd4_test"} {
 
    set comp_opts "+define+DDR_X8"

} elseif {$testname == "ddr5_reset_test_x8"} {
 
    set comp_opts "+define+DDR_X8"
 
} elseif {$testname == "ddr5_conseq_tccd5_test"} {
 
    set comp_opts "+define+DDR_X8"
 
} elseif {$testname == "ddr5_2act_without_pre_sb_test_x8"} {
 
    set comp_opts "+define+DDR_X8"
 
} elseif {$testname == "ddr5_wr_rd_without_act_test_x8"} {
 
    set comp_opts "+define+DDR_X8"

} elseif {$testname == "ddr5_write_AP_test_x8"} {

    set comp_opts "+define+DDR_X8"

} elseif {$testname == "ddr5_read_AP_test_x8"} {

    set comp_opts "+define+DDR_X8"

} elseif {$testname == "ddr5_write_DM_test_x8"} {

    set comp_opts "+define+DDR_X8"

} elseif {$testname == "ddr5_write_DM_test_x16"} {

    set comp_opts "+define+DDR_X16"

} elseif {$testname == "ddr5_test_crc"} {

    set comp_opts "+define+DDR_X8"

} elseif {$testname == "ddr5_test_corrupt_crc"} {

    set comp_opts "+define+DDR_X8"
    
} elseif {$testname == "ddr5_test_crc_m_wr"} {

    set comp_opts "+define+DDR_X8"

} elseif {$testname == "ddr5_precharge_pd_test.sv"} {

    set comp_opts "+define+DDR_X8"

} elseif {$testname == "ddr5_active_pd_test.sv"} {

    set comp_opts "+define+DDR_X8"

} elseif {$testname == "ddr5_test_mr_fill"} {

    set comp_opts "+define+DDR_X8"

} elseif {$testname == "ddr5_rd_without_wr_bl16_test"} {

    set comp_opts "+define+DDR_X8"


} elseif {$testname == "ddr5_wr_bl16_otf_bc8_1600_test"} {

    set comp_opts "+define+DDR_X8"

} elseif {$testname == "ddr5_wr_bl16_otf_bl32_1600_test"} {

    set comp_opts "+define+DDR_X4"

} elseif {$testname == "ddr5_wr_bl32_test"} {

    set comp_opts "+define+DDR_X4"

} elseif {$testname == "ddr5_bl32_wap_x4_test"} {

    set comp_opts "+define+DDR_X4"
    
} elseif {$testname == "ddr5_mul_wr_bl32_x4_test"} {

    set comp_opts "+define+DDR_X4"

} elseif {$testname == "ddr5_time_par_test"} {

    set comp_opts "+define+DDR_X16+INJECTING_TIMING_ERROR"

} elseif {$testname == "ddr5_mul_wr_bl16_1600_x16_test"} {

    set comp_opts "+define+DDR_X16"

} elseif {$testname == "ddr5_mul_wr_bl16_1600_x4_test"} {

    set comp_opts "+define+DDR_X4"

} elseif {$testname == "ddr5_mul_wr_bl16_1600_x8_test"} {

    set comp_opts "+define+DDR_X8"

} elseif {$testname == "ddr5_act4_wr_pre_same_bg_1600_test"} {


} elseif {$testname == "ddr5_wr_rd_test_x4"} {

    set comp_opts "+define+DDR_X4"

} elseif {$testname == "ddr5_wr_rd_test_x16"} {

    set comp_opts "+define+DDR_X16"

} elseif {$testname == "ddr5_wr_rd_test_x8"} {

    set comp_opts "+define+DDR_X8"

 
}






#==================================================
# FREQUENCY SELECTION
#==================================================

set ddr5_freq 2400

switch -- $ddr5_freq {
    1600 {
        append comp_opts "+define+DDR5_FREQ_1600"
    }
    2400 {
        append comp_opts "+define+DDR5_FREQ_2400"
    }
    2800 {
        append comp_opts "+define+DDR5_FREQ_2800"
    }
    3200 {
        append comp_opts "+define+DDR5_FREQ_3200"
    }
    default {
        error "Unsupported DDR5 frequency: $ddr5_freq"
    }
}


 
 
# ==========================================

# Valid Tests

# ==========================================
 
transcript quietly
 
set valid_tests {

    ddr5_test

    ddr5_test_x8

    ddr5_mul_conseq_wr_rd_db_x8_test

    ddr5_mul_nonconseq_wr_rd_sb_x8_test

    ddr5_mul_con_noncon_wr_rd_x8_test

    ddr5_2act_without_pre_sb_test_x8

    ddr5_act4_wr_pre_same_bg_1600_test

    ddr5_wr_rd_without_act_test_x8

    ddr5_mul_wr_bl16_1600_x16_test
    
    ddr5_mul_wr_bl16_1600_x8_test

    ddr5_mul_wr_bl16_1600_x4_test

    ddr5_conseq_tccd1_test

    ddr5_conseq_tccd2_test

    ddr5_conseq_tccd3_test

    ddr5_conseq_tccd4_test

    ddr5_conseq_tccd5_test
 
    ddr5_tFAW_4bank_1600_test
    
    ddr5_tFAW_bank_1600_test
    
    ddr5_all_cmd_fsm_test
    
    ddr5_bl16_bc8otf_wap_test
    
    ddr5_mul_wr_bl16_otf_bc8_test
   
    ddr5_wr_bl32_test
    
    ddr5_mul_wr_bl32otf_x4_test

    ddr5_write_AP_test_x8

     ddr5_read_AP_test_x8

     ddr5_write_DM_test_x8

     ddr5_write_DM_test_x16

     ddr5_wr_rd_test_x16

     ddr5_wr_rd_test_x8

     ddr5_wr_rd_test_x4

     ddr5_test_corrupt_crc
    
     ddr5_test_crc

     ddr5_test_crc_m_wr

     ddr5_test_mr_fill

     ddr5_active_pd_test
   
     ddr5_precharge_pd_test

     ddr5_rd_without_wr_bl16_test

     ddr5_wr_bl16_otf_bc8_1600_test
    
     ddr5_wr_bl16_otf_bl32_1600_test
     
     ddr5_mul_wr_bl32_x4_test
     
     ddr5_bl32_wap_x4_test
     
     ddr5_time_par_test
     
     ddr5_all_cmd_fsm_test

     ddr5_reset_test_x8 
    
}

# ==========================================

# Check whether test is valid

# ==========================================

if {[lsearch $valid_tests $testname] == -1} {
 


    puts "\033\[31m"


    puts ""

    puts "================================="

    puts "ERROR : INVALID TESTNAME"

    puts "================================="

    puts ""


    puts "Given Test : $testname"

    puts ""


    puts "\033\[0m"


    quit -f

}

# ==========================================

# Print Switches

# ==========================================

puts ""

puts "================================="

puts "Running Test      : $testname"

puts "Compile Switches : $comp_opts"

puts "Run Switches     : $run_opts"

puts "================================="

# ==========================================

# Log/Wave files

# ==========================================

file mkdir results/$testname

set logfile "./results/$testname/${testname}.log"

set wavefile "./results/$testname/${testname}.wlf"

set qwavefile "./results/$testname/qwave.db"

set complog "./results/$testname/comp.log"

# ==========================================

# Library

# ==========================================

vlib work

vmap work work

# ==========================================

# Compile and checks whether compile is passed or not

# ==========================================
 
   set comp_status [catch {
       vlog -work work -sv \
        ../Design/ddr5_pkg.sv \
        ../Design/ddr5_speed_profile.sv \
        ../Design/ddr5_density_profile.sv \
        ../Design/ddr5_address_map.sv \
        ../Design/ddr5_alert_controller.sv \
        ../Design/ddr5_bank_controller.sv \
        ../Design/ddr5_burst_controller.sv \
        ../Design/ddr5_cmd_capture.sv \
        ../Design/ddr5_column_address_latch.sv \
        ../Design/ddr5_column_decoder.sv \
        ../Design/ddr5_command_decoder.sv \
        ../Design/ddr5_dq_driver.sv \
        ../Design/ddr5_dq_receiver.sv \
        ../Design/ddr5_init_fsm.sv \
        ../Design/ddr5_io_gating.sv \
        ../Design/ddr5_memory_array.sv \
        ../Design/ddr5_mode_register_file.sv \
        ../Design/ddr5_mpc_controller.sv \
        ../Design/ddr5_odt_vref_zq.sv \
        ../Design/ddr5_phy_digital.sv \
        ../Design/ddr5_power_controller.sv \
        ../Design/ddr5_read_data_path.sv \
        ../Design/ddr5_read_fifo.sv \
        ../Design/ddr5_refresh_controller.sv \
        ../Design/ddr5_row_buffer.sv \
        ../Design/ddr5_row_decoder.sv \
        ../Design/ddr5_timing_manager.sv \
        ../Design/ddr5_training_controller.sv \
        ../Design/ddr5_write_data_path.sv \
        ../Design/ddr5_write_fifo.sv \
        ../Design/ddr5_sdram_sanity.sv \
        ../Design/ddr5_crc.sv \
        ../Design/ddr5_ecc.sv \
        ../Design/ddr5_ecc_scrub.sv \
        ../Design/ddr5_loopback_controller.sv \
        ../Design/ddr5_ppr_controller.sv \
        ../config/ddr5_tb_pkg.sv \
        ../top/ddr5_interface.sv \
        ../sequences/ddr5_seq_pkg.sv \
        ../agents/ddr5_agent_pkg.sv \
        ../env/ddr5_env_pkg.sv \
        ../tests/ddr5_test_pkg.sv \
        ../top/ddr5_top.sv \
        $comp_opts \
        -l $complog
} comp_result] 
 
# ==========================================
# Compile
# ==========================================

set compile_cmd [list vlog -work work -sv]

set source_files {
    ../Design/ddr5_pkg.sv
    ../Design/ddr5_speed_profile.sv
    ../Design/ddr5_density_profile.sv
    ../Design/ddr5_address_map.sv
    ../Design/ddr5_alert_controller.sv
    ../Design/ddr5_bank_controller.sv
    ../Design/ddr5_burst_controller.sv
    ../Design/ddr5_cmd_capture.sv
    ../Design/ddr5_column_address_latch.sv
    ../Design/ddr5_column_decoder.sv
    ../Design/ddr5_command_decoder.sv
    ../Design/ddr5_dq_driver.sv
    ../Design/ddr5_dq_receiver.sv
    ../Design/ddr5_init_fsm.sv
    ../Design/ddr5_io_gating.sv
    ../Design/ddr5_memory_array.sv
    ../Design/ddr5_mode_register_file.sv
    ../Design/ddr5_mpc_controller.sv
    ../Design/ddr5_odt_vref_zq.sv
    ../Design/ddr5_phy_digital.sv
    ../Design/ddr5_power_controller.sv
    ../Design/ddr5_read_data_path.sv
    ../Design/ddr5_read_fifo.sv
    ../Design/ddr5_refresh_controller.sv
    ../Design/ddr5_row_buffer.sv
    ../Design/ddr5_row_decoder.sv
    ../Design/ddr5_timing_manager.sv
    ../Design/ddr5_training_controller.sv
    ../Design/ddr5_write_data_path.sv
    ../Design/ddr5_write_fifo.sv
    ../Design/ddr5_sdram_sanity.sv
    ../config/ddr5_tb_pkg.sv
    ../top/ddr5_interface.sv
    ../sequences/ddr5_seq_pkg.sv
    ../agents/ddr5_agent_pkg.sv
    ../env/ddr5_env_pkg.sv
    ../tests/ddr5_test_pkg.sv
    ../top/ddr5_top.sv
}

foreach src $source_files {
    if {![file exists $src]} {
        puts "ERROR: Source file not found: $src"
        quit -f
    }
    lappend compile_cmd $src
}

if {$comp_opts ne ""} {
    lappend compile_cmd $comp_opts
}

lappend compile_cmd -l $complog

puts "Compile command: $compile_cmd"

set comp_status [catch {eval $compile_cmd} comp_result]

if {$comp_status != 0} {
    puts ""
    puts "================================="
    puts "       COMPILATION FAILED"
    puts "================================="
    puts "Reason: $comp_result"
    puts "Compile Log: [file normalize $complog]"
    puts "================================="
    quit -f
}

puts "Compilation command completed."

set fp [open $complog a]

puts $fp ""

puts $fp "================================="

puts $fp "COMPILE PASSED"

puts $fp "Time : [clock format [clock seconds]]"

puts $fp "================================="

close $fp

# ==========================================

# Simulation

# ==========================================

eval vsim -debugDB -voptargs=+acc work.ddr5_top +UVM_TESTNAME=$testname +UVM_VERBOSITY=UVM_LOW $run_opts -l $logfile -qwavedb=+wavefile=$qwavefile

# ==========================================

# Logging

# ==========================================

add log -r /ddr5_top/*

add wave -r /ddr5_top/*

add wave -r /ddr5_top/vif/*

# ==========================================

# Prevent auto exit

# ==========================================

onfinish stop

# ==========================================

# Run Simulation

# ==========================================

run -all

after 1000

# ==========================================

# Read logfile

# ==========================================

set fp [open $logfile r]

set log_data [read $fp]

close $fp

# ==========================================

# PASS / FAIL

# ==========================================

if {[regexp {UVM_ERROR :\s+[1-9]} $log_data] || \

    [regexp {UVM_FATAL :\s+[1-9]} $log_data]} {

    puts "\033\[31m"

    puts "================================="

    puts "         TEST FAILED"

    puts "================================="

    puts "\033\[0m"

    puts ""

    puts "Log File  : [file normalize $logfile]"

    puts "Wave File : [file normalize $qwavefile]"

    puts ""

} else {

    puts ""

    puts "Log File  : [file normalize $logfile]"

    puts "Wave File : [file normalize $qwavefile]"

    puts ""

    puts "\033\[32m"

    puts "================================="

    puts "         TEST PASSED"

    puts "================================="

    puts "\033\[0m"

} 

quit -f

 

