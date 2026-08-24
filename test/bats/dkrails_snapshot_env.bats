#!/usr/bin/env bats
# shellcheck disable=SC2034

load test_helper.bash

snapshot_has_line() {
    printf '%s\n' "$_DKRAILS_ENV_SNAPSHOT" | grep -Fx -- "$1"
}

snapshot_lacks_text() {
    ! printf '%s\n' "$_DKRAILS_ENV_SNAPSHOT" | grep -Fq -- "$1"
}

setup() {
    load_dkrails_library
    unset_dkrails_vars
    unset _DKRAILS_ENV_SNAPSHOT
    cd "$BATS_TEST_TMPDIR" || exit 1
}

@test "produces an empty snapshot when no DKRAILS_ environment variables are exported" {
    dkrails_snapshot_env

    assert_equal "$_DKRAILS_ENV_SNAPSHOT" ""
}

@test "captures only exported DKRAILS_ variables" {
    export DKRAILS_EXPORTED="visible"
    DKRAILS_SHELL_ONLY="hidden"
    export OTHER_VARIABLE="other"
    export _DKRAILS_INTERNAL="internal"

    dkrails_snapshot_env

    snapshot_has_line "export DKRAILS_EXPORTED='visible'"
    snapshot_lacks_text "DKRAILS_SHELL_ONLY="
    snapshot_lacks_text "OTHER_VARIABLE="
    snapshot_lacks_text "_DKRAILS_INTERNAL="
}

@test "captures all exported DKRAILS_* variables, not just the first one" {
    export DKRAILS_TEST_A="one"
    export DKRAILS_TEST_B="two"
    dkrails_snapshot_env
    snapshot_has_line "export DKRAILS_TEST_A='one'"
    snapshot_has_line "export DKRAILS_TEST_B='two'"
}

@test "restores an exported empty value instead of keeping a later override" {
    export DKRAILS_EMPTY=""

    dkrails_snapshot_env
    DKRAILS_EMPTY="from-config"
    dkrails_restore_env

    assert_equal "$DKRAILS_EMPTY" ""
    assert_equal "${_DKRAILS_ENV_SNAPSHOT+set}" ""
}

@test "restores shell metacharacters and single quotes literally without executing them" {
    local dollar_marker="${BATS_TEST_TMPDIR}/created-by-dollar-substitution"
    local backtick_marker="${BATS_TEST_TMPDIR}/created-by-backticks"
    local original_value="\$(touch ${dollar_marker}) \`touch ${backtick_marker}\` ; keep * literal and 'quoted' text"

    export DKRAILS_COMPLEX="$original_value"

    dkrails_snapshot_env
    DKRAILS_COMPLEX="mutated"
    dkrails_restore_env

    assert_equal "$DKRAILS_COMPLEX" "$original_value"
    refute [ -e "$dollar_marker" ]
    refute [ -e "$backtick_marker" ]
}

@test "restores variables with export attribute even if they were unset in between" {
    export DKRAILS_TARGET="value"

    dkrails_snapshot_env

    unset DKRAILS_TARGET
    dkrails_restore_env

    run sh -c 'printf "%s" "$DKRAILS_TARGET"'
    assert_equal "$output" "value"
}

@test "captures and restores values containing literal newlines" {
    export DKRAILS_MULTILINE="first line
second line"

    dkrails_snapshot_env
    DKRAILS_MULTILINE="overridden"
    dkrails_restore_env

    assert_equal "$DKRAILS_MULTILINE" "first line
second line"
}
