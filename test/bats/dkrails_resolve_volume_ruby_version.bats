#!/usr/bin/env bats

load test_helper.bash

setup() {
    load_dkrails_library
    unset_dkrails_vars
}

install_docker_stub() {
    docker() {
        printf '%s\n' "${DKRAILS_TEST_DOCKER_RUBY_VERSION:-1.2.9}"
        return "${DKRAILS_TEST_DOCKER_RUBY_VERSION_STATUS:-0}"
    }
}

@test "extracts a major-minor-patch version from a plain tag without docker" {
    run dkrails_resolve_volume_ruby_version "1.2.3" "ruby:1.2.3"
    assert_success
    assert_output "1.2.3"
}

@test "extracts a major-minor-patch version from a suffixed tag without docker" {
    run dkrails_resolve_volume_ruby_version "1.2.3-slim-foo" "ruby:1.2.3-slim-foo"
    assert_success
    assert_output "1.2.3"
}

@test "extracts only the first three version segments without docker" {
    run dkrails_resolve_volume_ruby_version "1.2.3.4-bookworm" "ruby:1.2.3.4-bookworm"
    assert_success
    assert_output "1.2.3"
}

@test "queries the image when the tag lacks a patch version" {
    install_docker_stub
    run dkrails_resolve_volume_ruby_version "4.0-foo" "ruby:4.0-foo"
    assert_success
    assert_output "1.2.9"
}

@test "queries the image when the tag lacks a minor version" {
    install_docker_stub
    run dkrails_resolve_volume_ruby_version "4-foo" "ruby:4-foo"
    assert_success
    assert_output "1.2.9"
}

@test "queries the image when the tag has no numeric version" {
    install_docker_stub
    run dkrails_resolve_volume_ruby_version "bar" "ruby:bar"
    assert_success
    assert_output "1.2.9"
}

@test "queries the image when a platform tag contains a version-like suffix" {
    install_docker_stub
    run dkrails_resolve_volume_ruby_version "alpine3.23.1" "ruby:alpine3.23.1"
    assert_success
    assert_output "1.2.9"
}

@test "propagates docker failures when querying the image Ruby version" {
    install_docker_stub
    DKRAILS_TEST_DOCKER_RUBY_VERSION_STATUS=77

    run dkrails_resolve_volume_ruby_version "latest" "ruby:latest"

    assert_failure 77
}
