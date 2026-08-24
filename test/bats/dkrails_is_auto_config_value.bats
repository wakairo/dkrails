#!/usr/bin/env bats

load test_helper.bash

setup() {
    load_dkrails_library
    unset_dkrails_vars
}

# Returning 0 distinguishes a returned status from the required exit status 1.
call_is_auto_config_value_and_succeed_on_return() {
    if dkrails_is_auto_config_value "$1"; then
        :
    fi

    return 0
}

@test "returns status 1 for a normal literal configuration value without exiting" {
    local status

    if dkrails_is_auto_config_value "literal"; then
        status=0
    else
        status=$?
    fi

    assert_equal "$status" "1"
}

@test "returns status 0 for :AUTO" {
    dkrails_is_auto_config_value ":AUTO"
}

@test "exits with status 1 for an unsupported reserved configuration value" {
    run call_is_auto_config_value_and_succeed_on_return ":RESET"

    assert_failure 1
    assert_output 'dkrails: error: unsupported reserved DKRAILS configuration value: ":RESET"'
}
