#!/usr/bin/env bats
# shellcheck disable=SC2034,SC2317

load test_helper.bash

install_dkrails_image_exists_stub() {
    dkrails_image_exists() {
        DKRAILS_TEST_IMAGE_LOOKUP_NAME="$1"
        return "${DKRAILS_TEST_IMAGE_EXISTS_STATUS}"
    }
}

install_build_image_stub() {
    dkrails_build_image() {
        DKRAILS_TEST_BUILD_IMAGE_NAME="${_DKRAILS_IMAGE_NAME}"
        return "${DKRAILS_TEST_BUILD_IMAGE_STATUS}"
    }
}

setup() {
    load_dkrails_library
    unset_dkrails_vars

    DKRAILS_IMAGE_REPO="dkrails-sample_app"
    DKRAILS_RUBY_VERSION="3.3.7"
    DKRAILS_RUBY_VERSION_SUFFIX=""

    DKRAILS_TEST_IMAGE_LOOKUP_NAME=""
    DKRAILS_TEST_IMAGE_EXISTS_STATUS=0
    DKRAILS_TEST_BUILD_IMAGE_NAME=""
    DKRAILS_TEST_BUILD_IMAGE_STATUS=0

    install_dkrails_image_exists_stub
    install_build_image_stub
}

@test "selects the upstream ruby image without checking or building" {
    DKRAILS_IMAGE_REPO="ruby"
    DKRAILS_RUBY_VERSION="3.2.2"

    dkrails_ensure_image

    assert_equal "$_DKRAILS_IMAGE_NAME" "ruby:3.2.2"
    assert_equal "$DKRAILS_TEST_IMAGE_LOOKUP_NAME" ""
    assert_equal "$DKRAILS_TEST_BUILD_IMAGE_NAME" ""
}

@test "reuses an existing project image" {
    DKRAILS_TEST_IMAGE_EXISTS_STATUS=0

    dkrails_ensure_image

    assert_equal "$_DKRAILS_IMAGE_NAME" "dkrails-sample_app:3.3.7"
    assert_equal "$DKRAILS_TEST_IMAGE_LOOKUP_NAME" "dkrails-sample_app:3.3.7"
    assert_equal "$DKRAILS_TEST_BUILD_IMAGE_NAME" ""
}

@test "builds a missing project image" {
    DKRAILS_TEST_IMAGE_EXISTS_STATUS=1

    dkrails_ensure_image

    assert_equal "$_DKRAILS_IMAGE_NAME" "dkrails-sample_app:3.3.7"
    assert_equal "$DKRAILS_TEST_IMAGE_LOOKUP_NAME" "dkrails-sample_app:3.3.7"
    assert_equal "$DKRAILS_TEST_BUILD_IMAGE_NAME" "dkrails-sample_app:3.3.7"
}

@test "builds a missing project image with a Ruby version suffix" {
    DKRAILS_RUBY_VERSION_SUFFIX="-bookworm"
    DKRAILS_TEST_IMAGE_EXISTS_STATUS=1

    dkrails_ensure_image

    assert_equal "$_DKRAILS_IMAGE_NAME" "dkrails-sample_app:3.3.7-bookworm"
    assert_equal "$DKRAILS_TEST_IMAGE_LOOKUP_NAME" "dkrails-sample_app:3.3.7-bookworm"
    assert_equal "$DKRAILS_TEST_BUILD_IMAGE_NAME" "dkrails-sample_app:3.3.7-bookworm"
}

@test "propagates image lookup failures" {
    dkrails_image_exists() { exit 81; }

    run dkrails_ensure_image

    assert_failure 81
}

@test "propagates build failures" {
    DKRAILS_TEST_IMAGE_EXISTS_STATUS=1
    DKRAILS_TEST_BUILD_IMAGE_STATUS=82

    run dkrails_ensure_image

    assert_failure 82
}
