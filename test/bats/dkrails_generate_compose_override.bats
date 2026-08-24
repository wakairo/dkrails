#!/usr/bin/env bats
# shellcheck disable=SC2034

load test_helper.bash

readonly _SERVICES_PLACEHOLDER='services: {}'

read_compose_override() {
    cat "$_DKRAILS_COMPOSE_OVERRIDE_FILE"
}

setup() {
    load_dkrails_library
    unset_dkrails_vars
    cd "$BATS_TEST_TMPDIR" || exit 1
    mkdir -p "$(dirname "$_DKRAILS_COMPOSE_OVERRIDE_FILE")"
}

@test "writes a minimal placeholder when DKRAILS_PORTS is unset" {
    dkrails_generate_compose_override

    assert [ -f "$_DKRAILS_COMPOSE_OVERRIDE_FILE" ]
    assert_equal "$(read_compose_override)" "$_SERVICES_PLACEHOLDER"
}

@test "writes a minimal placeholder when DKRAILS_PORTS is an empty string" {
    DKRAILS_PORTS=""

    dkrails_generate_compose_override

    assert_equal "$(read_compose_override)" "$_SERVICES_PLACEHOLDER"
}

@test "writes a minimal placeholder when DKRAILS_PORTS is whitespace only" {
    DKRAILS_PORTS="     "

    dkrails_generate_compose_override

    assert_equal "$(read_compose_override)" "services: {}"
}

@test "rewrites the whole file when the port configuration changes" {
    DKRAILS_PORTS="3000:3000 1234:1234"
    dkrails_generate_compose_override

    DKRAILS_PORTS=""
    dkrails_generate_compose_override
    assert_equal "$(read_compose_override)" "$_SERVICES_PLACEHOLDER"

    DKRAILS_PORTS="4000:4000"
    dkrails_generate_compose_override
    assert_equal "$(read_compose_override)" $'services:\n  rails-app:\n    ports:\n      - "4000:4000"'
}

@test "writes one quoted port entry per whitespace-separated token" {
    DKRAILS_PORTS="  7000   5000:5001  1234-1236:2234-2236    "

    dkrails_generate_compose_override

    assert_equal "$(read_compose_override)" $'services:\n  rails-app:\n    ports:\n      - "7000"\n      - "5000:5001"\n      - "1234-1236:2234-2236"'
}

@test "treats glob characters in port values as literals without altering the caller's globbing" {
    touch "port_dummy_1" "port_dummy_2"
    DKRAILS_PORTS="* port_dummy_?"

    dkrails_generate_compose_override

    assert_equal "$(read_compose_override)" $'services:\n  rails-app:\n    ports:\n      - "*"\n      - "port_dummy_?"'

    set -- port_dummy_*
    assert_equal "$*" "port_dummy_1 port_dummy_2"
}
