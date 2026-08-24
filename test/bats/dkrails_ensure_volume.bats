#!/usr/bin/env bats
# shellcheck disable=SC2016,SC2034,SC2317

load test_helper.bash

expected_volume_name() {
    local tail="$1"
    printf 'dkrails-gem_home-u%s-g%s-%s\n' \
        "$(id -u)" \
        "$(id -g)" \
        "${tail}"
}

assert_string_contains() {
    local haystack="$1"
    local needle="$2"

    if [[ "${haystack}" != *"${needle}"* ]]; then
        fail "expected string to contain: ${needle}
actual string: ${haystack}"
    fi
}

install_docker_stub() {
    docker() {
        case "$1:$2" in
        volume:ls)
            printf '%s' "${DKRAILS_TEST_DOCKER_VOLUME_LS_OUTPUT}"
            return "${DKRAILS_TEST_DOCKER_VOLUME_LS_STATUS}"
            ;;
        volume:create)
            DKRAILS_TEST_CREATED_VOLUME="$3"
            return "${DKRAILS_TEST_DOCKER_VOLUME_CREATE_STATUS}"
            ;;
        volume:rm)
            DKRAILS_TEST_REMOVED_VOLUME="$3"
            return "${DKRAILS_TEST_DOCKER_VOLUME_RM_STATUS}"
            ;;
        run:--rm)
            shift 2
            if [ "${1:-}" = "--userns=host" ]; then
                DKRAILS_TEST_PERMISSION_INIT_USERNS_MODE="host"
                shift
            fi
            if [ "${1:-}" = "--user" ] && [ "${2:-}" = "0:0" ]; then
                DKRAILS_TEST_PERMISSION_INIT_RAN=1
                DKRAILS_TEST_PERMISSION_INIT_ARGS="$*"
                return "${DKRAILS_TEST_DOCKER_PERMISSION_RUN_STATUS}"
            fi
            printf '%s\n' "${DKRAILS_TEST_DOCKER_RUBY_VERSION}"
            return "${DKRAILS_TEST_DOCKER_RUBY_VERSION_STATUS}"
            ;;
        esac

        fail "unexpected docker call: $*"
    }
}

setup() {
    load_dkrails_library
    unset_dkrails_vars
    cd "$BATS_TEST_TMPDIR" || exit 1

    DKRAILS_TEST_CREATED_VOLUME=""
    DKRAILS_TEST_PERMISSION_INIT_RAN=0
    DKRAILS_TEST_PERMISSION_INIT_ARGS=""
    DKRAILS_TEST_PERMISSION_INIT_USERNS_MODE=""
    DKRAILS_TEST_REMOVED_VOLUME=""
    DKRAILS_TEST_DOCKER_VOLUME_LS_OUTPUT=""
    DKRAILS_TEST_DOCKER_VOLUME_LS_STATUS=0
    DKRAILS_TEST_DOCKER_VOLUME_CREATE_STATUS=0
    DKRAILS_TEST_DOCKER_VOLUME_RM_STATUS=0
    DKRAILS_TEST_DOCKER_PERMISSION_RUN_STATUS=0
    DKRAILS_TEST_DOCKER_RUBY_VERSION="1.2.9"
    DKRAILS_TEST_DOCKER_RUBY_VERSION_STATUS=0

    _DKRAILS_DOCKER_MODE="normal"
    _DKRAILS_HOST_UID="$(id -u)"
    _DKRAILS_HOST_GID="$(id -g)"
    _DKRAILS_CONTAINER_USER="${_DKRAILS_HOST_UID}:${_DKRAILS_HOST_GID}"
    _DKRAILS_DOCKER_RUN_MODE_ARGS="--user ${_DKRAILS_CONTAINER_USER}"
    _DKRAILS_MODE_COMPOSE_FILE="$(project_root)/share/compose.mode-${_DKRAILS_DOCKER_MODE}.yaml"

    install_docker_stub
}

@test "reuses an existing Ruby-version-only GEM_HOME volume" {
    local volume_name

    _DKRAILS_IMAGE_TAG="1.2.3"
    _DKRAILS_IMAGE_NAME="ruby:${_DKRAILS_IMAGE_TAG}"
    volume_name="$(expected_volume_name "${_DKRAILS_IMAGE_TAG}")"
    DKRAILS_TEST_DOCKER_VOLUME_LS_OUTPUT="${volume_name}"

    dkrails_ensure_volume

    assert_equal "$_DKRAILS_VOLUME_NAME" "${volume_name}"
    assert_equal "${DKRAILS_TEST_CREATED_VOLUME}" ""
    assert_equal "${DKRAILS_TEST_PERMISSION_INIT_RAN}" "0"
    assert_equal "${DKRAILS_TEST_REMOVED_VOLUME}" ""
}

@test "creates and initializes a missing Ruby-version-only GEM_HOME volume" {
    local volume_name

    _DKRAILS_IMAGE_TAG="1.2.3"
    _DKRAILS_IMAGE_NAME="ruby:${_DKRAILS_IMAGE_TAG}"
    volume_name="$(expected_volume_name "${_DKRAILS_IMAGE_TAG}")"

    dkrails_ensure_volume

    assert_equal "$_DKRAILS_VOLUME_NAME" "${volume_name}"
    assert_equal "${DKRAILS_TEST_CREATED_VOLUME}" "${volume_name}"
    assert_equal "${DKRAILS_TEST_PERMISSION_INIT_RAN}" "1"
    assert_equal "${DKRAILS_TEST_PERMISSION_INIT_USERNS_MODE}" ""
    assert_equal "${DKRAILS_TEST_REMOVED_VOLUME}" ""
}

@test "initializes permissions with a hardened default helper image" {
    _DKRAILS_IMAGE_TAG="1.2.3"
    _DKRAILS_IMAGE_NAME="ruby:${_DKRAILS_IMAGE_TAG}"

    dkrails_ensure_volume

    assert_equal "${DKRAILS_TEST_PERMISSION_INIT_RAN}" "1"
    assert_string_contains "${DKRAILS_TEST_PERMISSION_INIT_ARGS}" "--network none"
    assert_string_contains "${DKRAILS_TEST_PERMISSION_INIT_ARGS}" "--cap-drop ALL"
    assert_string_contains "${DKRAILS_TEST_PERMISSION_INIT_ARGS}" "--cap-add CHOWN"
    assert_string_contains "${DKRAILS_TEST_PERMISSION_INIT_ARGS}" "--security-opt no-new-privileges"
    assert_string_contains "${DKRAILS_TEST_PERMISSION_INIT_ARGS}" "--read-only"
    assert_string_contains "${DKRAILS_TEST_PERMISSION_INIT_ARGS}" "--entrypoint /bin/sh"
    assert_string_contains "${DKRAILS_TEST_PERMISSION_INIT_ARGS}" "busybox:latest"
    assert_string_contains "${DKRAILS_TEST_PERMISSION_INIT_ARGS}" 'chmod 700 "$3" && chown "$1:$2" "$3"'
}

@test "uses configured helper image for permission initialization" {
    _DKRAILS_IMAGE_TAG="1.2.3"
    _DKRAILS_IMAGE_NAME="ruby:${_DKRAILS_IMAGE_TAG}"
    DKRAILS_VOLUME_INIT_IMAGE="ruby:latest"

    dkrails_ensure_volume

    assert_equal "${DKRAILS_TEST_PERMISSION_INIT_RAN}" "1"
    assert_string_contains "${DKRAILS_TEST_PERMISSION_INIT_ARGS}" "ruby:latest"
}

@test "creates but does not chown a missing GEM_HOME volume in rootless mode" {
    local volume_name

    _DKRAILS_DOCKER_MODE="rootless"
    _DKRAILS_CONTAINER_USER="0:0"
    _DKRAILS_DOCKER_RUN_MODE_ARGS="--user ${_DKRAILS_CONTAINER_USER} --env BUNDLE_SILENCE_ROOT_WARNING=1"
    _DKRAILS_MODE_COMPOSE_FILE="$(project_root)/share/compose.mode-${_DKRAILS_DOCKER_MODE}.yaml"
    _DKRAILS_IMAGE_TAG="1.2.3"
    _DKRAILS_IMAGE_NAME="ruby:${_DKRAILS_IMAGE_TAG}"
    volume_name="$(expected_volume_name "${_DKRAILS_IMAGE_TAG}")"

    dkrails_ensure_volume

    assert_equal "$_DKRAILS_VOLUME_NAME" "${volume_name}"
    assert_equal "${DKRAILS_TEST_CREATED_VOLUME}" "${volume_name}"
    assert_equal "${DKRAILS_TEST_PERMISSION_INIT_RAN}" "0"
    assert_equal "${DKRAILS_TEST_PERMISSION_INIT_USERNS_MODE}" ""
    assert_equal "${DKRAILS_TEST_REMOVED_VOLUME}" ""
}

@test "initializes a missing GEM_HOME volume with userns host in remap mode" {
    local volume_name

    _DKRAILS_DOCKER_MODE="userns-remap"
    _DKRAILS_CONTAINER_USER="${_DKRAILS_HOST_UID}:${_DKRAILS_HOST_GID}"
    _DKRAILS_DOCKER_RUN_MODE_ARGS="--userns=host --user ${_DKRAILS_CONTAINER_USER}"
    _DKRAILS_MODE_COMPOSE_FILE="$(project_root)/share/compose.mode-${_DKRAILS_DOCKER_MODE}.yaml"
    _DKRAILS_IMAGE_TAG="1.2.3"
    _DKRAILS_IMAGE_NAME="ruby:${_DKRAILS_IMAGE_TAG}"
    volume_name="$(expected_volume_name "${_DKRAILS_IMAGE_TAG}")"

    dkrails_ensure_volume

    assert_equal "$_DKRAILS_VOLUME_NAME" "${volume_name}"
    assert_equal "${DKRAILS_TEST_CREATED_VOLUME}" "${volume_name}"
    assert_equal "${DKRAILS_TEST_PERMISSION_INIT_RAN}" "1"
    assert_equal "${DKRAILS_TEST_PERMISSION_INIT_USERNS_MODE}" "host"
    assert_equal "${DKRAILS_TEST_REMOVED_VOLUME}" ""
}

@test "creates and initializes a missing GEM_HOME volume with an ABI suffix" {
    local volume_name

    _DKRAILS_IMAGE_TAG="1.2.3-foo"
    _DKRAILS_IMAGE_NAME="sample_app:${_DKRAILS_IMAGE_TAG}"
    volume_name="$(expected_volume_name "1.2.3-foo")"

    dkrails_ensure_volume

    assert_equal "$_DKRAILS_VOLUME_NAME" "${volume_name}"
    assert_equal "${DKRAILS_TEST_CREATED_VOLUME}" "${volume_name}"
    assert_equal "${DKRAILS_TEST_PERMISSION_INIT_RAN}" "1"
    assert_equal "${DKRAILS_TEST_REMOVED_VOLUME}" ""
}

@test "uses the image Ruby version when the tag is latest" {
    local volume_name

    _DKRAILS_IMAGE_TAG="latest"
    _DKRAILS_IMAGE_NAME="ruby:${_DKRAILS_IMAGE_TAG}"
    DKRAILS_TEST_DOCKER_RUBY_VERSION="1.2.9"
    volume_name="$(expected_volume_name "1.2.9")"

    dkrails_ensure_volume

    assert_equal "$_DKRAILS_VOLUME_NAME" "${volume_name}"
    assert_equal "${DKRAILS_TEST_CREATED_VOLUME}" "${volume_name}"
    assert_equal "${DKRAILS_TEST_PERMISSION_INIT_RAN}" "1"
    assert_equal "${DKRAILS_TEST_REMOVED_VOLUME}" ""
}

@test "treats partial volume name matches as missing" {
    local volume_name

    _DKRAILS_IMAGE_TAG="1.2.3"
    _DKRAILS_IMAGE_NAME="ruby:${_DKRAILS_IMAGE_TAG}"
    volume_name="$(expected_volume_name "${_DKRAILS_IMAGE_TAG}")"
    DKRAILS_TEST_DOCKER_VOLUME_LS_OUTPUT="${volume_name}-other"

    dkrails_ensure_volume

    assert_equal "$_DKRAILS_VOLUME_NAME" "${volume_name}"
    assert_equal "${DKRAILS_TEST_CREATED_VOLUME}" "${volume_name}"
    assert_equal "${DKRAILS_TEST_PERMISSION_INIT_RAN}" "1"
    assert_equal "${DKRAILS_TEST_REMOVED_VOLUME}" ""
}

@test "propagates Ruby version detection failures" {
    _DKRAILS_IMAGE_TAG="latest"
    _DKRAILS_IMAGE_NAME="ruby:${_DKRAILS_IMAGE_TAG}"
    DKRAILS_TEST_DOCKER_RUBY_VERSION_STATUS=76

    run dkrails_ensure_volume

    assert_failure 76
}

@test "propagates docker volume lookup failures" {
    _DKRAILS_IMAGE_TAG="1.2.3"
    _DKRAILS_IMAGE_NAME="ruby:${_DKRAILS_IMAGE_TAG}"
    DKRAILS_TEST_DOCKER_VOLUME_LS_STATUS=77

    run dkrails_ensure_volume

    assert_failure 77
}

@test "propagates docker volume create failures" {
    _DKRAILS_IMAGE_TAG="1.2.3"
    _DKRAILS_IMAGE_NAME="ruby:${_DKRAILS_IMAGE_TAG}"
    DKRAILS_TEST_DOCKER_VOLUME_CREATE_STATUS=78

    run dkrails_ensure_volume

    assert_failure 78
}

@test "reports permission initialization failures with the target volume" {
    local volume_name

    _DKRAILS_IMAGE_TAG="1.2.3"
    _DKRAILS_IMAGE_NAME="ruby:${_DKRAILS_IMAGE_TAG}"
    volume_name="$(expected_volume_name "${_DKRAILS_IMAGE_TAG}")"
    DKRAILS_TEST_DOCKER_PERMISSION_RUN_STATUS=42

    run dkrails_ensure_volume

    assert_failure 42
    assert_output --partial "dkrails: error: failed to initialize permissions for volume \"${volume_name}\""
}

@test "preserves permission initialization status even when cleanup fails" {
    local volume_name

    _DKRAILS_IMAGE_TAG="1.2.3"
    _DKRAILS_IMAGE_NAME="ruby:${_DKRAILS_IMAGE_TAG}"
    volume_name="$(expected_volume_name "${_DKRAILS_IMAGE_TAG}")"
    DKRAILS_TEST_DOCKER_PERMISSION_RUN_STATUS=42
    DKRAILS_TEST_DOCKER_VOLUME_RM_STATUS=79

    run dkrails_ensure_volume

    assert_failure 42
    assert_output --partial "dkrails: error: failed to initialize permissions for volume \"${volume_name}\""
}
