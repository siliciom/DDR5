
#========================================================
# DDR5 REGRESSION
#========================================================

# Run:
#   vsim -c -do regression.do
#
# Custom regression name:
#   vsim -c -do "set regression_name smoke; do regression.do"
#
# Coverage is always enabled.
#
# Results:
#   Regression/<regression_name>/<frequency>/<testname>/
#   coverage_reports/<regression_name>/<frequency>/
#   covhtmlreport/<regression_name>/<frequency>/html/

#========================================================
# CLEAN WORK LIBRARY
#========================================================
if {[file exists work]} {
    vdel -all
}
vlib work
vmap work work

#========================================================
# USER CONFIGURATION
#========================================================
if {![info exists regression_name]} {
    set regression_name "ddr5_regression"
}

# Run every listed test at each frequency.
set ddr5_frequencies {1600 2400 2800 3200}

#========================================================
# DDR5 TEST LIST
#========================================================
set test_list {
    ddr5_test
    ddr5_test_x8
    ddr5_wr_rd_test_x16
    ddr5_wr_rd_test_x8
    ddr5_wr_rd_test_x4
    ddr5_mul_wr_bl16_1600_x16_test
    ddr5_mul_wr_bl16_1600_x8_test
    ddr5_mul_wr_bl16_1600_x4_test
    ddr5_write_AP_test_x8
    ddr5_read_AP_test_x8
    ddr5_write_DM_test_x8
    ddr5_write_DM_test_x16
    ddr5_2act_without_pre_sb_test_x8
    ddr5_act4_wr_pre_same_bg_1600_test
    ddr5_all_cmd_fsm_test
    ddr5_wr_rd_without_act_test_x8
    ddr5_mul_conseq_wr_rd_db_x8_test
    ddr5_mul_nonconseq_wr_rd_sb_x8_test
    ddr5_mul_con_noncon_wr_rd_x8_test
    ddr5_conseq_tccd1_test
    ddr5_conseq_tccd2_test
    ddr5_conseq_tccd3_test
    ddr5_conseq_tccd4_test
    ddr5_conseq_tccd5_test
    ddr5_tFAW_4bank_1600_test
    ddr5_tFAW_bank_1600_test
    ddr5_wr_bl32_test
    ddr5_mul_wr_bl32otf_x4_test
    ddr5_mul_wr_bl32_x4_test
    ddr5_bl16_bc8otf_wap_test
    ddr5_mul_wr_bl16_otf_bc8_test
    ddr5_wr_bl16_otf_bc8_1600_test
    ddr5_wr_bl16_otf_bl32_1600_test
    ddr5_rd_without_wr_bl16_test
    ddr5_bl32_wap_x4_test
    ddr5_reset_test_x8
    ddr5_test_crc
    ddr5_test_corrupt_crc
    ddr5_test_crc_m_wr
    ddr5_precharge_pd_test
    ddr5_active_pd_test
    ddr5_time_par_test
    ddr5_test_mr_fill
}

#========================================================
# DDR5 RTL / TESTBENCH SOURCE FILES
#========================================================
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
    ../Design/ddr5_sdram_crc.sv
    ../Design/ddr5_sdram_ecc.sv
    ../Design/ddr5_sdram_ecc_scrub.sv
    ../Design/ddr5_sdram_loopback_controller.sv
    ../Design/ddr5_sdram_ppr_controller.sv
    ../sequences/ddr5_seq_pkg.sv
    ../top/ddr5_interface.sv
    ../agents/ddr5_agent_pkg.sv
    ../env/ddr5_env_pkg.sv
    ../tests/ddr5_test_pkg.sv
    ../config/ddr5_tb_pkg.sv
    ../top/ddr5_top.sv
}

#========================================================
# PASS / FAIL CHECK
#========================================================
proc check_result {logfile testname} {

    if {![file exists $logfile]} {
        puts "FAILED : $testname (log file not found)"
        return "FAIL"
    }

    set fh [open $logfile r]
    set content [read $fh]
    close $fh

    set error_count 0
    set fatal_count 0

    regexp {UVM_ERROR\s*:\s*([0-9]+)} $content -> error_count
    regexp {UVM_FATAL\s*:\s*([0-9]+)} $content -> fatal_count

    if {$error_count > 0 || $fatal_count > 0} {
        puts "FAILED : $testname (UVM_ERROR=$error_count UVM_FATAL=$fatal_count)"
        return "FAIL"
    }

    # A missing UVM summary is not considered a successful test.
    if {![regexp {UVM_ERROR\s*:} $content] ||
        ![regexp {UVM_FATAL\s*:} $content]} {

        puts "FAILED : $testname (UVM summary not found)"
        return "FAIL"
    }

    puts "PASSED : $testname"
    return "PASS"
}

#========================================================
# TEST-SPECIFIC COMPILE OPTIONS
#========================================================
proc get_test_comp_opts {testname} {

    switch -- $testname {

        ddr5_mul_wr_bl16_1600_x4_test -
        ddr5_mul_wr_bl32otf_x4_test -
        ddr5_wr_bl16_otf_bl32_1600_test -
        ddr5_wr_bl32_test -
        ddr5_bl32_wap_x4_test -
        ddr5_mul_wr_bl32_x4_test -
        ddr5_wr_rd_test_x4 {

            return "+define+DDR_X4"
        }
   
        ddr5_time_par_test {
           
            return "+define+DDR_X16+INJECTING_TIMING_ERROR"
        }

        ddr5_write_DM_test_x16 -
        ddr5_mul_wr_bl16_1600_x16_test -
        ddr5_wr_rd_test_x16 {

            return "+define+DDR_X16"
        }

        ddr5_test -
        ddr5_act4_wr_pre_same_bg_1600_test {

            return ""
        }
        

        default {
            return "+define+DDR_X8"
        }
    }
}

#========================================================
# REGRESSION COUNTERS
#========================================================
set pass_count 0
set fail_count 0
set fail_list {}
set total_count 0
set last_compile_key "__NONE__"

#========================================================
# CHECK SOURCE FILES
#========================================================
foreach src $source_files {

    if {![file exists $src]} {
        puts "ERROR: Source file not found: $src"
        quit -f
    }
}

#========================================================
# MAIN REGRESSION LOOP
#========================================================
foreach ddr5_freq $ddr5_frequencies {

    puts ""
    puts "=================================================="
    puts "       STARTING DDR5 FREQUENCY: ${ddr5_freq} MT/s"
    puts "=================================================="

    switch -- $ddr5_freq {

        1600 {
            set freq_define "+define+DDR5_FREQ_1600"
        }

        2400 {
            set freq_define "+define+DDR5_FREQ_2400"
        }

        2800 {
            set freq_define "+define+DDR5_FREQ_2800"
        }

        3200 {
            set freq_define "+define+DDR5_FREQ_3200"
        }

        default {
            puts "ERROR: Unsupported DDR5 frequency: $ddr5_freq"
            quit -f
        }
    }

    foreach testname $test_list {

        incr total_count

        set seed [expr {int(rand()*1000000) + 1}]

        set test_comp_opts [get_test_comp_opts $testname]
        set comp_opts "$test_comp_opts $freq_define"
        set compile_key $comp_opts

        puts ""
        puts "=================================================="
        puts "FREQUENCY : ${ddr5_freq} MT/s"
        puts "TEST      : $testname"
        puts "SEED      : $seed"
        puts "COMP_OPTS : $comp_opts"
        puts "=================================================="

        set test_dir "./Regression/$regression_name/${ddr5_freq}/$testname"

        file mkdir $test_dir

        set logfile "$test_dir/run.log"
        set complog "$test_dir/comp.log"

        #------------------------------------------------
        # COVERAGE OUTPUT DIRECTORY
        #------------------------------------------------
        set cov_dir "./coverage_reports/$regression_name/$ddr5_freq"

        file mkdir $cov_dir

        set ucdb_file "$cov_dir/${testname}.ucdb"

        # Remove old UCDB before rerunning this test.
        if {[file exists $ucdb_file]} {
            file delete -force $ucdb_file
        }

        #------------------------------------------------
        # COMPILE ONLY WHEN COMPILE DEFINES CHANGE
        # COVERAGE IS ALWAYS ENABLED
        #------------------------------------------------
        if {$compile_key ne $last_compile_key} {

            set cov_compile_opts {-cover bsectf +fcover}

            puts "COMPILING DDR5 RTL for $testname at $ddr5_freq MT/s"

            set compile_cmd [list vlog -work work -sv]

            foreach opt $cov_compile_opts {
                lappend compile_cmd $opt
            }

            foreach src $source_files {
                lappend compile_cmd $src
            }

            foreach opt $test_comp_opts {
                lappend compile_cmd $opt
            }

            lappend compile_cmd $freq_define
            lappend compile_cmd -l $complog

            set comp_status [catch {
                eval $compile_cmd >@stdout 2>@stderr
            } comp_result]

            if {$comp_status != 0} {

                puts "COMPILE FAILED : $testname at $ddr5_freq MT/s"
                puts $comp_result

                incr fail_count
                lappend fail_list "${ddr5_freq}:${testname}:COMPILE"

                set last_compile_key "__COMPILE_FAILED__"

                continue
            }

            set last_compile_key $compile_key

        } else {

            puts "SKIPPING COMPILE: same compile defines as previous test"
        }

        #------------------------------------------------
        # SIMULATION COVERAGE OPTIONS
        #------------------------------------------------
        set sim_cov_opts {-coverage -cvgperinstance}

        set do_cmd "coverage save -onexit {$ucdb_file}; run -all; quit -f"

        #------------------------------------------------
        # SIMULATION
        #------------------------------------------------
        set sim_cmd [list vsim -c]

        foreach opt $sim_cov_opts {
            lappend sim_cmd $opt
        }

        lappend sim_cmd -debugDB
        lappend sim_cmd -voptargs=+acc
        lappend sim_cmd work.ddr5_top
        lappend sim_cmd "+UVM_TESTNAME=$testname"
        lappend sim_cmd +UVM_VERBOSITY=UVM_LOW
        lappend sim_cmd -l $logfile
        lappend sim_cmd -sv_seed $seed
        lappend sim_cmd -do $do_cmd

        set sim_status [catch {
            eval exec $sim_cmd >@stdout 2>@stderr
        } sim_result]

        if {$sim_status != 0} {

            puts "ELAB / SIMULATION FAILED : $testname at $ddr5_freq MT/s"
            puts $sim_result

            # Do not merge an incomplete simulation UCDB.
            if {[file exists $ucdb_file]} {
                file delete -force $ucdb_file
            }

            incr fail_count
            lappend fail_list "${ddr5_freq}:${testname}:SIM"

            continue
        }

        #------------------------------------------------
        # PASS / FAIL
        #------------------------------------------------
        set result [check_result $logfile $testname]

        if {$result eq "PASS"} {

            incr pass_count

        } else {

            incr fail_count
            lappend fail_list "${ddr5_freq}:${testname}"
        }

        puts "COMPLETED : $testname at $ddr5_freq MT/s"
    }
}

#========================================================
# MERGE COVERAGE PER FREQUENCY
#========================================================
foreach ddr5_freq $ddr5_frequencies {

    puts ""
    puts "=================================================="
    puts "MERGING COVERAGE FOR ${ddr5_freq} MT/s"
    puts "=================================================="

    set cov_dir "./coverage_reports/$regression_name/$ddr5_freq"

    set merged_ucdb "$cov_dir/merged_coverage.ucdb"

    if {![file exists $cov_dir]} {

        puts "NO COVERAGE DIRECTORY FOUND for $ddr5_freq MT/s"
        continue
    }

    #----------------------------------------------------
    # REMOVE PREVIOUS MERGED UCDB
    #----------------------------------------------------
    if {[file exists $merged_ucdb]} {
        file delete -force $merged_ucdb
    }

    #----------------------------------------------------
    # COLLECT INDIVIDUAL TEST UCDB FILES
    # Only UCDB files belonging to the current test list
    # are included in the merge.
    #----------------------------------------------------
    set ucdb_files {}

    foreach testname $test_list {

        set test_ucdb "$cov_dir/${testname}.ucdb"

        if {[file exists $test_ucdb]} {
            lappend ucdb_files $test_ucdb
        }
    }

    if {[llength $ucdb_files] == 0} {

        puts "NO UCDB FILES FOUND for $ddr5_freq MT/s"
        continue
    }

    puts "UCDB FILE COUNT : [llength $ucdb_files]"

    #----------------------------------------------------
    # MERGE UCDB FILES
    #----------------------------------------------------
    set merge_cmd [list vcover merge $merged_ucdb]

    foreach ucdb $ucdb_files {
        lappend merge_cmd $ucdb
    }

    set merge_status [catch {
        eval $merge_cmd
    } merge_result]

    if {$merge_status != 0} {

        puts "COVERAGE MERGE FAILED for $ddr5_freq MT/s"
        puts $merge_result

        continue
    }

    puts "COVERAGE MERGED SUCCESSFULLY"
    puts "MERGED UCDB : $merged_ucdb"

    #----------------------------------------------------
    # GENERATE HTML COVERAGE REPORT
    #----------------------------------------------------
    set html_dir "./covhtmlreport/$regression_name/$ddr5_freq/html"

    # Recreate report directory to avoid stale HTML files.
    if {[file exists $html_dir]} {
        file delete -force $html_dir
    }

    file mkdir $html_dir

    set html_file "$html_dir/index.html"

    set report_cmd [list \
        vcover report \
        -details \
        -cvg \
        -code bsectf \
        -html \
        -output $html_file \
        $merged_ucdb \
    ]

    set report_status [catch {
        eval $report_cmd
    } report_result]

    if {$report_status != 0} {

        puts "COVERAGE HTML REPORT FAILED for $ddr5_freq MT/s"
        puts $report_result

    } else {

        puts "COVERAGE HTML REPORT GENERATED SUCCESSFULLY"
        puts "HTML REPORT : $html_file"
    }
}

#========================================================
# MERGE COVERAGE ACROSS ALL FREQUENCIES
#========================================================

puts ""
puts "=================================================="
puts "       MERGING OVERALL DDR5 COVERAGE"
puts "=================================================="

#--------------------------------------------------------
# OVERALL COVERAGE DIRECTORY
#--------------------------------------------------------
set overall_cov_dir "./coverage_reports/$regression_name/overall"

file mkdir $overall_cov_dir

set overall_ucdb "$overall_cov_dir/merged_all_frequencies.ucdb"

# Remove previous overall UCDB.
if {[file exists $overall_ucdb]} {
    file delete -force $overall_ucdb
}

#--------------------------------------------------------
# COLLECT FREQUENCY-LEVEL MERGED UCDB FILES
#--------------------------------------------------------
set overall_ucdb_files {}

foreach ddr5_freq $ddr5_frequencies {

    set freq_ucdb "./coverage_reports/$regression_name/$ddr5_freq/merged_coverage.ucdb"

    if {[file exists $freq_ucdb]} {

        lappend overall_ucdb_files $freq_ucdb

        puts "ADDING COVERAGE : $ddr5_freq MT/s"

    } else {

        puts "SKIPPING COVERAGE : $ddr5_freq MT/s (UCDB not found)"
    }
}

#--------------------------------------------------------
# MERGE ALL FREQUENCY UCDB FILES
#--------------------------------------------------------
if {[llength $overall_ucdb_files] == 0} {

    puts "NO FREQUENCY UCDB FILES FOUND"
    puts "OVERALL COVERAGE MERGE SKIPPED"

} else {

    puts "TOTAL FREQUENCY UCDB FILES : [llength $overall_ucdb_files]"

    set overall_merge_cmd [list vcover merge $overall_ucdb]

    foreach ucdb $overall_ucdb_files {
        lappend overall_merge_cmd $ucdb
    }

    set overall_merge_status [catch {
        eval $overall_merge_cmd
    } overall_merge_result]

    if {$overall_merge_status != 0} {

        puts "OVERALL COVERAGE MERGE FAILED"
        puts $overall_merge_result

    } else {

        puts "OVERALL COVERAGE MERGED SUCCESSFULLY"
        puts "OVERALL UCDB : $overall_ucdb"

        #------------------------------------------------
        # GENERATE OVERALL HTML COVERAGE REPORT
        #------------------------------------------------
        set overall_html_dir "./covhtmlreport/$regression_name/overall/html"

        if {[file exists $overall_html_dir]} {
            file delete -force $overall_html_dir
        }

        file mkdir $overall_html_dir

        set overall_html_file "$overall_html_dir/index.html"

        set overall_report_cmd [list \
            vcover report \
            -details \
            -cvg \
            -code bsectf \
            -html \
            -output $overall_html_file \
            $overall_ucdb \
        ]

        set overall_report_status [catch {
            eval $overall_report_cmd
        } overall_report_result]

        if {$overall_report_status != 0} {

            puts "OVERALL HTML COVERAGE REPORT FAILED"
            puts $overall_report_result

        } else {

            puts "OVERALL HTML COVERAGE REPORT GENERATED SUCCESSFULLY"
            puts "OVERALL HTML REPORT : $overall_html_file"
        }
    }
}

#========================================================
# FINAL REGRESSION SUMMARY
#========================================================
puts ""
puts "=================================================="
puts "              DDR5 REGRESSION SUMMARY"
puts "=================================================="

puts "FREQUENCIES  : $ddr5_frequencies"
puts "TOTAL RUNS   : $total_count"
puts "PASSED RUNS  : $pass_count"
puts "FAILED RUNS  : $fail_count"

puts "=================================================="

if {$fail_count > 0} {

    puts "FAILED TESTCASES:"

    foreach failed_test $fail_list {
        puts "  $failed_test"
    }
}

puts "=================================================="
puts "DDR5 REGRESSION COMPLETED"
puts "=================================================="

quit -f

