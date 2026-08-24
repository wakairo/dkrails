#!/usr/bin/env bats
# shellcheck disable=SC2030,SC2031,SC2034

load test_helper.bash

setup() {
    load_dkrails_library
    unset_dkrails_vars
    DKRAILS_PROJECT_NAME="prj_set_at_setup"
    DKRAILS_DOCKERFILE="${BATS_TEST_TMPDIR}/Dockerfile"
    rm -f "$DKRAILS_DOCKERFILE"
}

@test "preserves DKRAILS_IMAGE_REPO when it is already set" {
    DKRAILS_IMAGE_REPO="myrepo"
    dkrails_resolve_image_repo
    assert_equal "$DKRAILS_IMAGE_REPO" "myrepo"

    touch "$DKRAILS_DOCKERFILE"
    dkrails_resolve_image_repo
    assert_equal "$DKRAILS_IMAGE_REPO" "myrepo"
}

@test "resolves to project-specific image when DKRAILS_IMAGE_REPO is unset and Dockerfile exists" {
    touch "$DKRAILS_DOCKERFILE"
    DKRAILS_PROJECT_NAME="myprj"
    dkrails_resolve_image_repo
    assert_equal "$DKRAILS_IMAGE_REPO" "dkrails-myprj"
}

@test "exits with an unbound-variable error when DKRAILS_PROJECT_NAME is unset" {
    unset DKRAILS_PROJECT_NAME
    touch "$DKRAILS_DOCKERFILE"
    run dkrails_resolve_image_repo
    assert_failure
    assert_output --regexp "DKRAILS_PROJECT_NAME.*unbound variable"
}

@test "sets DKRAILS_IMAGE_REPO to 'dkrails-' when DKRAILS_PROJECT_NAME is empty and Dockerfile exists" {
    touch "$DKRAILS_DOCKERFILE"
    DKRAILS_PROJECT_NAME=""
    dkrails_resolve_image_repo
    assert_equal "$DKRAILS_IMAGE_REPO" "dkrails-"
}

@test "falls back to 'ruby' when no Dockerfile exists" {
    dkrails_resolve_image_repo
    assert_equal "$DKRAILS_IMAGE_REPO" "ruby"
}

@test "treats an empty DKRAILS_IMAGE_REPO as unset and falls back to 'ruby'" {
    DKRAILS_IMAGE_REPO=""
    dkrails_resolve_image_repo
    assert_equal "$DKRAILS_IMAGE_REPO" "ruby"
}

@test "treats an empty DKRAILS_DOCKERFILE as a non-existent file" {
    DKRAILS_PROJECT_NAME="x"
    DKRAILS_DOCKERFILE=""
    dkrails_resolve_image_repo
    assert_equal "$DKRAILS_IMAGE_REPO" "ruby"
}

@test "exits with an unbound-variable error when DKRAILS_DOCKERFILE is unset" {
    unset DKRAILS_DOCKERFILE
    run dkrails_resolve_image_repo
    assert_failure
    assert_output --regexp "DKRAILS_DOCKERFILE.*unbound variable"
}
