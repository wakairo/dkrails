#!/usr/bin/env bats
# shellcheck disable=SC2034,SC2317

load test_helper.bash

install_docker_stub() {
    docker() {
        case "$1:$2" in
        image:ls)
            printf '%s' "${DKRAILS_TEST_DOCKER_IMAGE_LS_OUTPUT:-}"
            return "${DKRAILS_TEST_DOCKER_IMAGE_LS_STATUS:-0}"
            ;;
        esac

        fail "unexpected docker call: $*"
    }
}

setup() {
    load_dkrails_library
    unset_dkrails_vars
    install_docker_stub
}

@test "returns success when a matching local image exists" {
    DKRAILS_TEST_DOCKER_IMAGE_LS_OUTPUT="sha256:abc123"

    dkrails_image_exists "dkrails-sample_app:3.3.7"
}

@test "returns failure when no matching local image exists" {
    run dkrails_image_exists "dkrails-sample_app:3.3.7"

    assert_failure 1
}

@test "propagates docker image lookup failures" {
    DKRAILS_TEST_DOCKER_IMAGE_LS_STATUS=77

    run dkrails_image_exists "dkrails-sample_app:3.3.7"

    assert_failure 77
}
