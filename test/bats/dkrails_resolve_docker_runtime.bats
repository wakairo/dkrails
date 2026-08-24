#!/usr/bin/env bats
# shellcheck disable=SC2317

load test_helper.bash

install_docker_info_stub() {
    docker() {
        case "$1:$2" in
        info:--format)
            printf '%s\n' "${DKRAILS_TEST_DOCKER_SECURITY_OPTIONS}"
            return "${DKRAILS_TEST_DOCKER_INFO_STATUS}"
            ;;
        esac

        fail "unexpected docker call: $*"
    }
}

setup() {
    load_dkrails_library
    unset_dkrails_vars

    _DKRAILS_SCRIPT_DIR="$(project_root)/bin"
    DKRAILS_TEST_DOCKER_SECURITY_OPTIONS=$'name=seccomp,profile=builtin\nname=cgroupns'
    DKRAILS_TEST_DOCKER_INFO_STATUS=0

    install_docker_info_stub
}

@test "resolves normal rootful Docker runtime settings" {
    dkrails_resolve_docker_runtime

    assert_equal "$_DKRAILS_DOCKER_MODE" "normal"
    assert_equal "$_DKRAILS_HOST_UID" "$(id -u)"
    assert_equal "$_DKRAILS_HOST_GID" "$(id -g)"
    assert_equal "$_DKRAILS_CONTAINER_USER" "$(id -u):$(id -g)"
    assert_equal "$_DKRAILS_DOCKER_RUN_MODE_ARGS" "--user $(id -u):$(id -g)"
    assert_equal "$_DKRAILS_MODE_COMPOSE_FILE" "$(project_root)/bin/../share/compose.mode-normal.yaml"
}

@test "resolves rootless Docker runtime settings" {
    DKRAILS_TEST_DOCKER_SECURITY_OPTIONS=$'name=seccomp,profile=builtin\nname=rootless\nname=cgroupns'

    dkrails_resolve_docker_runtime

    assert_equal "$_DKRAILS_DOCKER_MODE" "rootless"
    assert_equal "$_DKRAILS_HOST_UID" "$(id -u)"
    assert_equal "$_DKRAILS_HOST_GID" "$(id -g)"
    assert_equal "$_DKRAILS_CONTAINER_USER" "0:0"
    assert_equal "$_DKRAILS_DOCKER_RUN_MODE_ARGS" "--user 0:0 --env BUNDLE_SILENCE_ROOT_WARNING=1"
    assert_equal "$_DKRAILS_MODE_COMPOSE_FILE" "$(project_root)/bin/../share/compose.mode-rootless.yaml"
}

@test "resolves userns-remap Docker runtime settings" {
    DKRAILS_TEST_DOCKER_SECURITY_OPTIONS=$'name=seccomp,profile=builtin\nname=userns\nname=cgroupns'

    dkrails_resolve_docker_runtime

    assert_equal "$_DKRAILS_DOCKER_MODE" "userns-remap"
    assert_equal "$_DKRAILS_HOST_UID" "$(id -u)"
    assert_equal "$_DKRAILS_HOST_GID" "$(id -g)"
    assert_equal "$_DKRAILS_CONTAINER_USER" "$(id -u):$(id -g)"
    assert_equal "$_DKRAILS_DOCKER_RUN_MODE_ARGS" "--userns=host --user $(id -u):$(id -g)"
    assert_equal "$_DKRAILS_MODE_COMPOSE_FILE" "$(project_root)/bin/../share/compose.mode-userns-remap.yaml"
}

@test "prefers rootless when Docker reports both rootless and userns" {
    DKRAILS_TEST_DOCKER_SECURITY_OPTIONS=$'name=userns\nname=rootless'

    dkrails_resolve_docker_runtime

    assert_equal "$_DKRAILS_DOCKER_MODE" "rootless"
    assert_equal "$_DKRAILS_CONTAINER_USER" "0:0"
}

@test "propagates docker info failures" {
    DKRAILS_TEST_DOCKER_INFO_STATUS=71

    run dkrails_resolve_docker_runtime

    assert_failure 71
}

@test "reports a missing internal Compose mode file" {
    _DKRAILS_SCRIPT_DIR="$BATS_TEST_TMPDIR/missing/bin"

    run dkrails_resolve_docker_runtime

    assert_failure 1
    assert_output --partial "dkrails: error: internal Compose mode file not found"
}
