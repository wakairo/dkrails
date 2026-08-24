#!/usr/bin/env bats
# shellcheck disable=SC2030,SC2031

load test_helper.bash

setup() {
    load_dkrails_library
    unset_dkrails_vars
    _DKRAILS_IMAGE_TAG="4.0.3-trixie"
}

@test "preserves an explicit GEM_HOME ABI suffix" {
    DKRAILS_GEM_HOME_ABI="kitten"
    dkrails_resolve_gem_home_abi
    assert_equal "$DKRAILS_GEM_HOME_ABI" "kitten"
}

@test "preserves an explicit empty GEM_HOME ABI suffix" {
    DKRAILS_GEM_HOME_ABI=""
    dkrails_resolve_gem_home_abi
    assert_equal "$DKRAILS_GEM_HOME_ABI" ""
}

@test "resolves latest to an empty ABI suffix" {
    unset DKRAILS_GEM_HOME_ABI
    _DKRAILS_IMAGE_TAG="latest"
    dkrails_resolve_gem_home_abi
    assert_equal "$DKRAILS_GEM_HOME_ABI" ""
}

@test "derives ABI suffix after a major-minor-patch version and hyphen" {
    dkrails_resolve_gem_home_abi
    assert_equal "$DKRAILS_GEM_HOME_ABI" "trixie"
}

@test "derives ABI suffix after a major-minor version and hyphen" {
    _DKRAILS_IMAGE_TAG="4.0-trixie"
    dkrails_resolve_gem_home_abi
    assert_equal "$DKRAILS_GEM_HOME_ABI" "trixie"
}

@test "derives ABI suffix after a major version and hyphen" {
    _DKRAILS_IMAGE_TAG="4-trixie"
    dkrails_resolve_gem_home_abi
    assert_equal "$DKRAILS_GEM_HOME_ABI" "trixie"
}

@test "derives ABI suffix after a version and underscore" {
    _DKRAILS_IMAGE_TAG="4.0.3_slim-trixie"
    dkrails_resolve_gem_home_abi
    assert_equal "$DKRAILS_GEM_HOME_ABI" "_slim-trixie"
}

@test "derives ABI suffix after a version without a separator" {
    _DKRAILS_IMAGE_TAG="4.0.7foo"
    dkrails_resolve_gem_home_abi
    assert_equal "$DKRAILS_GEM_HOME_ABI" "foo"
}

@test "resolves a version-only image tag to an empty ABI suffix" {
    _DKRAILS_IMAGE_TAG="4.0.3"
    dkrails_resolve_gem_home_abi
    assert_equal "$DKRAILS_GEM_HOME_ABI" ""
}

@test "uses an image tag without a leading version as the ABI suffix" {
    _DKRAILS_IMAGE_TAG="bookworm"
    dkrails_resolve_gem_home_abi
    assert_equal "$DKRAILS_GEM_HOME_ABI" "bookworm"
}

@test "derives ABI suffix after a long version prefix" {
    _DKRAILS_IMAGE_TAG="1.2.3.4.5-alpine3.23"
    dkrails_resolve_gem_home_abi
    assert_equal "$DKRAILS_GEM_HOME_ABI" ".4.5-alpine3.23"
}

@test "preserves version-like text in the derived ABI suffix" {
    _DKRAILS_IMAGE_TAG="1.2.3-4.5.6-alpine3.23"
    dkrails_resolve_gem_home_abi
    assert_equal "$DKRAILS_GEM_HOME_ABI" "4.5.6-alpine3.23"
}
