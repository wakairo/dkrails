#!/usr/bin/env bats
# shellcheck disable=SC2030,SC2031

load test_helper.bash

setup() {
    load_dkrails_library
    unset_dkrails_vars

    DKRAILS_SYS_CONF="$BATS_TEST_TMPDIR/sys/config"
    export HOME="$BATS_TEST_TMPDIR/home"
    export XDG_CONFIG_HOME="$BATS_TEST_TMPDIR/xdg"

    mkdir -p "$(dirname "$DKRAILS_SYS_CONF")" "$HOME" "$XDG_CONFIG_HOME"
    cd "$BATS_TEST_TMPDIR" || exit 1
}

@test "prepares a complete runtime configuration for entrypoint scripts" {
    enter_test_project_dir "sample-app"
    write_lines_to ".ruby-version" "ruby-3.3.7"
    write_lines_to ".dkrails/Dockerfile" "FROM ruby:3.3.7"

    dkrails_setup

    assert_equal "$DKRAILS_RUBY_VERSION" "3.3.7"
    assert_equal "$DKRAILS_IMAGE_REPO" "dkrails-sample_app"
    assert_equal "$DKRAILS_RUBY_VERSION_AT_NEW" "latest"
    assert_equal "$DKRAILS_PORTS" "127.0.0.1:3000:3000"
    assert_equal "$DKRAILS_PROJECT_NAME" "sample_app"
    assert_equal "$DKRAILS_DOCKERFILE" ".dkrails/Dockerfile"
    assert_equal "$DKRAILS_BUILD_CONTEXT" ".dkrails/build_context"
    assert_equal "$DKRAILS_COMPOSE_FILE" ".dkrails/compose.yaml"
}

@test "caller-exported DKRAILS variables override config and defaults even when exported empty" {
    enter_test_project_dir "env-wins"
    write_lines_to "$XDG_CONFIG_HOME/dkrails/config" \
        'DKRAILS_PORTS="9999:9999"' \
        'DKRAILS_RUBY_VERSION_AT_NEW="3.3.3"'

    export DKRAILS_PORTS=""
    export DKRAILS_RUBY_VERSION_AT_NEW="4.4.4"

    dkrails_setup

    assert_equal "$DKRAILS_PORTS" ""
    assert_equal "$DKRAILS_RUBY_VERSION_AT_NEW" "4.4.4"

    assert_equal "$DKRAILS_RUBY_VERSION" "latest"
    assert_equal "$DKRAILS_IMAGE_REPO" "ruby"
    assert_equal "$DKRAILS_PROJECT_NAME" "env_wins"
    assert_equal "$DKRAILS_DOCKERFILE" ".dkrails/Dockerfile"
    assert_equal "$DKRAILS_BUILD_CONTEXT" ".dkrails/build_context"
    assert_equal "$DKRAILS_COMPOSE_FILE" ".dkrails/compose.yaml"
}

@test "config values participate in setup before dynamic defaults fill the remaining runtime values" {
    enter_test_project_dir "configured-df"
    write_lines_to ".dkrails/config" \
        'DKRAILS_DOCKERFILE="containers/dev.Dockerfile"' \
        'DKRAILS_BUILD_CONTEXT="containers/build_context"'
    write_lines_to "containers/dev.Dockerfile" "FROM ruby:latest"

    dkrails_setup

    assert_equal "$DKRAILS_RUBY_VERSION" "latest"
    assert_equal "$DKRAILS_DOCKERFILE" "containers/dev.Dockerfile"
    assert_equal "$DKRAILS_BUILD_CONTEXT" "containers/build_context"
    assert_equal "$DKRAILS_PROJECT_NAME" "configured_df"
    assert_equal "$DKRAILS_IMAGE_REPO" "dkrails-configured_df"
    assert_equal "$DKRAILS_COMPOSE_FILE" ".dkrails/compose.yaml"
    assert_equal "$DKRAILS_PORTS" "127.0.0.1:3000:3000"
    assert_equal "$DKRAILS_RUBY_VERSION_AT_NEW" "latest"
}

@test ":AUTO in project config resets earlier config values to automatic defaults" {
    enter_test_project_dir "auto-config"
    write_lines_to ".ruby-version" "ruby-3.3.7"
    write_lines_to "$XDG_CONFIG_HOME/dkrails/config" \
        'DKRAILS_RUBY_VERSION="9.9.9"' \
        'DKRAILS_PORTS="9999:9999"'
    write_lines_to ".dkrails/config" \
        'DKRAILS_RUBY_VERSION=":AUTO"' \
        'DKRAILS_PORTS=":AUTO"'

    dkrails_setup

    assert_equal "$DKRAILS_RUBY_VERSION" "3.3.7"
    assert_equal "$DKRAILS_PORTS" "127.0.0.1:3000:3000"
}

@test ":AUTO in caller-exported variables resets config values to automatic defaults" {
    enter_test_project_dir "auto-env"
    write_lines_to ".ruby-version" "ruby-3.3.7"
    write_lines_to ".dkrails/config" \
        'DKRAILS_RUBY_VERSION="9.9.9"' \
        'DKRAILS_PORTS="9999:9999"'
    export DKRAILS_RUBY_VERSION=":AUTO"
    export DKRAILS_PORTS=":AUTO"

    dkrails_setup

    assert_equal "$DKRAILS_RUBY_VERSION" "3.3.7"
    assert_equal "$DKRAILS_PORTS" "127.0.0.1:3000:3000"
}
