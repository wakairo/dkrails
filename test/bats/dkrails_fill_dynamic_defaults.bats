#!/usr/bin/env bats
# shellcheck disable=SC2030,SC2031

load test_helper.bash

setup() {
    load_dkrails_library
    unset_dkrails_vars
    cd "$BATS_TEST_TMPDIR" || exit 1
}

@test "fills all default values when neither .ruby-version nor a Dockerfile exists" {
    enter_test_project_dir "plain_project"

    dkrails_fill_dynamic_defaults

    assert_equal "$DKRAILS_RUBY_VERSION" "latest"
    assert_equal "$DKRAILS_DOCKERFILE" ".dkrails/Dockerfile"
    assert_equal "$DKRAILS_BUILD_CONTEXT" ".dkrails/build_context"
    assert_equal "$DKRAILS_PROJECT_NAME" "plain_project"
    assert_equal "$DKRAILS_IMAGE_REPO" "ruby"
    assert_equal "$DKRAILS_RUBY_VERSION_AT_NEW" "latest"
    assert_equal "$DKRAILS_PORTS" "127.0.0.1:3000:3000"
    assert_equal "$DKRAILS_COMPOSE_FILE" ".dkrails/compose.yaml"
}

@test "derives project name before image repo so the default Dockerfile path produces a project-specific image" {
    enter_test_project_dir "!!sample-app__development??"
    write_lines_to ".ruby-version" "ruby-3.3.7"
    write_lines_to ".dkrails/Dockerfile" "FROM ruby:3.3.7"

    dkrails_fill_dynamic_defaults

    assert_equal "$DKRAILS_RUBY_VERSION" "3.3.7"
    assert_equal "$DKRAILS_DOCKERFILE" ".dkrails/Dockerfile"
    assert_equal "$DKRAILS_BUILD_CONTEXT" ".dkrails/build_context"
    assert_equal "$DKRAILS_PROJECT_NAME" "sample_app_devel"
    assert_equal "$DKRAILS_IMAGE_REPO" "dkrails-sample_app_devel"
    assert_equal "$DKRAILS_RUBY_VERSION_AT_NEW" "latest"
    assert_equal "$DKRAILS_PORTS" "127.0.0.1:3000:3000"
    assert_equal "$DKRAILS_COMPOSE_FILE" ".dkrails/compose.yaml"
}

@test "does not overwrite already-resolved values and stays stable across a second call after filesystem changes" {
    enter_test_project_dir "project_for_idempotency"
    write_lines_to ".ruby-version" "3.2.1"
    write_lines_to ".dkrails/Dockerfile" "FROM ruby:3.2.1"

    DKRAILS_RUBY_VERSION="8.8.8"
    DKRAILS_DOCKERFILE="custom/Dockerfile"
    DKRAILS_BUILD_CONTEXT="custom/build_context"
    DKRAILS_PROJECT_NAME="explicit_project"
    DKRAILS_IMAGE_REPO="custom/repo"
    DKRAILS_RUBY_VERSION_AT_NEW="7.7.7"
    DKRAILS_COMPOSE_FILE="custom/compose.yaml"
    DKRAILS_PORTS="5000:5001"
    dkrails_fill_dynamic_defaults

    assert_equal "$DKRAILS_RUBY_VERSION" "8.8.8"
    assert_equal "$DKRAILS_DOCKERFILE" "custom/Dockerfile"
    assert_equal "$DKRAILS_BUILD_CONTEXT" "custom/build_context"
    assert_equal "$DKRAILS_PROJECT_NAME" "explicit_project"
    assert_equal "$DKRAILS_IMAGE_REPO" "custom/repo"
    assert_equal "$DKRAILS_RUBY_VERSION_AT_NEW" "7.7.7"
    assert_equal "$DKRAILS_PORTS" "5000:5001"
    assert_equal "$DKRAILS_COMPOSE_FILE" "custom/compose.yaml"

    rm -f .ruby-version .dkrails/Dockerfile
    write_lines_to ".ruby-version" "not-a-version"
    dkrails_fill_dynamic_defaults

    assert_equal "$DKRAILS_RUBY_VERSION" "8.8.8"
    assert_equal "$DKRAILS_DOCKERFILE" "custom/Dockerfile"
    assert_equal "$DKRAILS_BUILD_CONTEXT" "custom/build_context"
    assert_equal "$DKRAILS_PROJECT_NAME" "explicit_project"
    assert_equal "$DKRAILS_IMAGE_REPO" "custom/repo"
    assert_equal "$DKRAILS_RUBY_VERSION_AT_NEW" "7.7.7"
    assert_equal "$DKRAILS_PORTS" "5000:5001"
    assert_equal "$DKRAILS_COMPOSE_FILE" "custom/compose.yaml"
}

@test "propagates ruby version parse failures instead of silently filling later defaults" {
    enter_test_project_dir "broken_ruby_version"
    write_lines_to ".ruby-version" "no-version-here"

    run dkrails_fill_dynamic_defaults

    assert_failure 1
    assert_output --partial 'dkrails: error: could not parse a version'
}

@test "lowercases DKRAILS_PROJECT_NAME" {
    enter_test_project_dir "Sample-App_DEV"

    dkrails_fill_dynamic_defaults

    assert_equal "$DKRAILS_PROJECT_NAME" "sample_app_dev"
}

@test "sanitizes DKRAILS_PROJECT_NAME by stripping trailing non-alphanumeric characters" {
    enter_test_project_dir "._0_-.2345678901234-------"

    dkrails_fill_dynamic_defaults

    assert_equal "$DKRAILS_PROJECT_NAME" "0_2345678901234"
}

@test "exits with non-zero status when PWD is unset" {
    unset PWD
    run dkrails_fill_dynamic_defaults
    assert_failure 1
    assert_output --partial 'dkrails: error: PWD can not be unset nor empty'
}

@test "exits with non-zero status when PWD is an empty string" {
    PWD=""
    run dkrails_fill_dynamic_defaults
    assert_failure 1
    assert_output --partial 'dkrails: error: PWD can not be unset nor empty'
}

@test "exits with non-zero status when the sanitized directory name becomes empty" {
    enter_test_project_dir "!!!___---"
    run dkrails_fill_dynamic_defaults
    assert_failure 1
    assert_output --partial 'dkrails: error: DKRAILS_PROJECT_NAME can not be empty'
}
