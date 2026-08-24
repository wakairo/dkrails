#!/usr/bin/env bats
# shellcheck disable=SC2034,SC2317

load test_helper.bash

setup() {
    load_dkrails_library
    unset_dkrails_vars

    DKRAILS_PROJECT_NAME="sample_app"

    docker() {
        printf '%s' "${DKRAILS_TEST_docker_PS_OUTPUT:-}"
        return "${DKRAILS_TEST_docker_PS_STATUS:-0}"
    }
}

@test "returns success when docker outputs a container id" {
    DKRAILS_TEST_docker_PS_OUTPUT="rails-container-id"

    dkrails_compose_rails_container_exists
}

@test "returns failure when no rails-app container exists" {
    run dkrails_compose_rails_container_exists

    assert_failure 1
}

@test "propagates docker ps failures" {
    DKRAILS_TEST_docker_PS_STATUS=125

    run dkrails_compose_rails_container_exists

    assert_failure 125
}
