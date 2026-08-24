#!/usr/bin/env bats

load test_helper.bash

setup() {
    load_dkrails_library
    cd "$BATS_TEST_TMPDIR" || exit 1
}

@test "creates the in-project home directory and succeeds when it already exists" {
    dkrails_ensure_home_dir
    assert [ -d "$_DKRAILS_VAR_DIR/home" ]

    dkrails_ensure_home_dir
    assert [ -d "$_DKRAILS_VAR_DIR/home" ]
}
