#!/usr/bin/env bats
# shellcheck disable=SC2317

load test_helper.bash

setup() {
    load_dkrails_library
    unset_dkrails_vars
    cd "$BATS_TEST_TMPDIR" || exit 1

    DKRAILS_DOCKERFILE=".dkrails/Dockerfile"
    DKRAILS_COMPOSE_FILE=".dkrails/compose.yaml"

    DKRAILS_TEST_RESOLVE_IMAGE_CALLS=0
    DKRAILS_TEST_BUILD_IMAGE_CALLS=0
    DKRAILS_TEST_RESOLVE_DOCKER_RUNTIME_CALLS=0
    DKRAILS_TEST_CONTAINER_EXISTS_STATUS=1
    DKRAILS_TEST_COMPOSE_CALLS=0
    DKRAILS_TEST_OUTPUT_FILE="${BATS_TEST_TMPDIR}/output"

    dkrails_resolve_image() {
        DKRAILS_TEST_RESOLVE_IMAGE_CALLS=$((DKRAILS_TEST_RESOLVE_IMAGE_CALLS + 1))
    }
    dkrails_build_image() {
        DKRAILS_TEST_BUILD_IMAGE_CALLS=$((DKRAILS_TEST_BUILD_IMAGE_CALLS + 1))
    }
    dkrails_resolve_docker_runtime() {
        DKRAILS_TEST_RESOLVE_DOCKER_RUNTIME_CALLS=$((DKRAILS_TEST_RESOLVE_DOCKER_RUNTIME_CALLS + 1))
    }
    dkrails_compose_rails_container_exists() {
        return "${DKRAILS_TEST_CONTAINER_EXISTS_STATUS}"
    }
    dkrails_ensure_volume() {
        return 0
    }
    dkrails_ensure_home_dir() {
        return 0
    }
    dkrails_docker_compose() {
        DKRAILS_TEST_COMPOSE_CALLS=$((DKRAILS_TEST_COMPOSE_CALLS + 1))
    }
}

@test "does nothing when the configured Dockerfile does not exist" {
    dkrails_apply_dockerfile >"$DKRAILS_TEST_OUTPUT_FILE"

    grep -Fq 'Dockerfile not found' "$DKRAILS_TEST_OUTPUT_FILE"
    grep -Fq 'nothing to apply' "$DKRAILS_TEST_OUTPUT_FILE"
    assert_equal "$DKRAILS_TEST_RESOLVE_IMAGE_CALLS" "0"
    assert_equal "$DKRAILS_TEST_BUILD_IMAGE_CALLS" "0"
    assert_equal "$DKRAILS_TEST_RESOLVE_DOCKER_RUNTIME_CALLS" "0"
}

@test "builds only when no Compose file exists" {
    write_lines_to "$DKRAILS_DOCKERFILE" "FROM ruby:latest"

    dkrails_apply_dockerfile >"$DKRAILS_TEST_OUTPUT_FILE"

    grep -Fq 'building the Rails image' "$DKRAILS_TEST_OUTPUT_FILE"
    assert_equal "$DKRAILS_TEST_RESOLVE_IMAGE_CALLS" "1"
    assert_equal "$DKRAILS_TEST_BUILD_IMAGE_CALLS" "1"
    assert_equal "$DKRAILS_TEST_RESOLVE_DOCKER_RUNTIME_CALLS" "0"
    assert_equal "$DKRAILS_TEST_COMPOSE_CALLS" "0"
}

@test "builds only when no Compose Rails container exists" {
    write_lines_to "$DKRAILS_DOCKERFILE" "FROM ruby:latest"
    write_lines_to "$DKRAILS_COMPOSE_FILE" "services: {}"

    dkrails_apply_dockerfile >"$DKRAILS_TEST_OUTPUT_FILE"

    grep -Fq 'only the image was rebuilt' "$DKRAILS_TEST_OUTPUT_FILE"
    assert_equal "$DKRAILS_TEST_RESOLVE_IMAGE_CALLS" "1"
    assert_equal "$DKRAILS_TEST_BUILD_IMAGE_CALLS" "1"
    assert_equal "$DKRAILS_TEST_RESOLVE_DOCKER_RUNTIME_CALLS" "0"
    assert_equal "$DKRAILS_TEST_COMPOSE_CALLS" "0"
}

@test "recreates the existing Compose Rails container and brings the environment up" {
    write_lines_to "$DKRAILS_DOCKERFILE" "FROM ruby:latest"
    write_lines_to "$DKRAILS_COMPOSE_FILE" "services: {}"
    DKRAILS_TEST_CONTAINER_EXISTS_STATUS=0

    dkrails_apply_dockerfile >"$DKRAILS_TEST_OUTPUT_FILE"

    assert_equal "$DKRAILS_TEST_RESOLVE_IMAGE_CALLS" "1"
    assert_equal "$DKRAILS_TEST_BUILD_IMAGE_CALLS" "1"
    assert_equal "$DKRAILS_TEST_RESOLVE_DOCKER_RUNTIME_CALLS" "1"
    assert_equal "$DKRAILS_TEST_COMPOSE_CALLS" "2"
}
