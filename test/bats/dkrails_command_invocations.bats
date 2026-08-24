#!/usr/bin/env bats
# shellcheck disable=SC2016,SC2034,SC2054

load test_helper.bash

reset_recorded_calls() {
    local i

    for ((i = 1; i <= ${DKRAILS_TEST_CALL_COUNT:-0}; i++)); do
        unset "DKRAILS_TEST_CALL_${i}"
    done

    DKRAILS_TEST_CALL_COUNT=0
}

record_call() {
    local var_name

    DKRAILS_TEST_CALL_COUNT=$((DKRAILS_TEST_CALL_COUNT + 1))
    var_name="DKRAILS_TEST_CALL_${DKRAILS_TEST_CALL_COUNT}"

    declare -g -a "$var_name"
    local -n ref="$var_name"
    ref=("$@")
}

bash_array_inspect() {
    local array_name="$1"
    local i
    local inspected="("
    local quoted
    local -n array="$array_name"

    for i in "${!array[@]}"; do
        printf -v quoted "%q" "${array[$i]}"
        inspected+="[$i]=$quoted "
    done

    inspected="${inspected% }"
    inspected+=")"
    printf "%s\n" "$inspected"
}

assert_array_equals() {
    local actual_name="$1"
    local expected_name="$2"
    local actual_inspect
    local expected_inspect

    actual_inspect="$(bash_array_inspect "$actual_name")"
    expected_inspect="$(bash_array_inspect "$expected_name")"

    if [ "$actual_inspect" != "$expected_inspect" ]; then
        batslib_print_kv_single_or_multi 8 \
            "expected" "$expected_inspect" \
            "actual" "$actual_inspect" |
            batslib_decorate "arrays differ" |
            fail
    fi
}

assert_recorded_call_equals() {
    local index="$1"
    local expected_name="$2"
    local actual_name="DKRAILS_TEST_CALL_${index}"

    if ! declare -p "$actual_name" >/dev/null 2>&1; then
        fail "recorded call $index does not exist"
    fi

    assert_array_equals "$actual_name" "$expected_name"
}

install_docker_stub() {
    docker() {
        record_call "$@"
        return 0
    }
}

install_exec_stub() {
    exec() {
        DKRAILS_TEST_BUILD_PORTS_COUNT_AT_EXEC="${DKRAILS_TEST_BUILD_PORTS_CALLS:-0}"
        record_call "$@"
        return 0
    }
}

install_env_stub() {
    env() {
        DKRAILS_TEST_GENERATE_COUNT_AT_ENV="${DKRAILS_TEST_GENERATE_OVERRIDE_CALLS:-0}"
        record_call "$@"
        return 0
    }
}

install_generate_compose_override_stub() {
    dkrails_generate_compose_override() {
        DKRAILS_TEST_GENERATE_OVERRIDE_CALLS=$((DKRAILS_TEST_GENERATE_OVERRIDE_CALLS + 1))
    }
}

install_build_ports_args_stub() {
    dkrails_build_ports_args() {
        DKRAILS_TEST_BUILD_PORTS_CALLS=$((DKRAILS_TEST_BUILD_PORTS_CALLS + 1))
        _DKRAILS_PORTS_ARGS="${DKRAILS_TEST_STUB_PORTS_ARGS:-}"
    }
}

install_stdout_is_tty_stub() {
    dkrails_stdout_is_tty() {
        return 0
    }
}

setup() {
    load_dkrails_library
    unset_dkrails_vars
    cd "$BATS_TEST_TMPDIR" || exit 1

    reset_recorded_calls
    DKRAILS_TEST_DOCKER_IMAGE_EXISTS_STATUS=0
    DKRAILS_TEST_GENERATE_OVERRIDE_CALLS=0
    DKRAILS_TEST_GENERATE_COUNT_AT_EXEC=""
    DKRAILS_TEST_BUILD_PORTS_CALLS=0
    DKRAILS_TEST_BUILD_PORTS_COUNT_AT_EXEC=""
    DKRAILS_TEST_STUB_PORTS_ARGS=""

    DKRAILS_IMAGE_REPO="dkrails-sample_app"
    DKRAILS_RUBY_VERSION="3.3.7"
    DKRAILS_RUBY_VERSION_SUFFIX=""
    DKRAILS_DOCKERFILE=".dkrails/Dockerfile"
    DKRAILS_BUILD_CONTEXT=".dkrails/build_context"
    DKRAILS_PROJECT_NAME="sample_app"
    DKRAILS_COMPOSE_FILE=".dkrails/compose.yaml"
    DKRAILS_RUBY_VERSION_AT_NEW="3.4.1"
    _DKRAILS_IMAGE_NAME="dkrails-sample_app:3.3.7"
    _DKRAILS_VOLUME_NAME="dkrails-gem_home-4.0.3"
    _DKRAILS_SCRIPT_DIR="/opt/dkrails/bin"
    _DKRAILS_DOCKER_MODE="normal"
    _DKRAILS_HOST_UID="$(id -u)"
    _DKRAILS_HOST_GID="$(id -g)"
    _DKRAILS_CONTAINER_USER="${_DKRAILS_HOST_UID}:${_DKRAILS_HOST_GID}"
    _DKRAILS_DOCKER_RUN_MODE_ARGS="--user ${_DKRAILS_CONTAINER_USER}"
    _DKRAILS_MODE_COMPOSE_FILE="/opt/dkrails/bin/../share/compose.mode-${_DKRAILS_DOCKER_MODE}.yaml"
    DKRAILS_TEST_RAILS_NEW_SCRIPT=$'\nset -eu\nver="$1"\nshift\ngem_out=$(gem install rails -v "${ver}") || exit $?\nreal_ver=$(printf "%s\\n" "${gem_out}" | sed -nE "/\\.gem([[:space:]]|\\$)/d; s/(^|.*[[:space:]])rails-([0-9][0-9A-Za-z.]*)([[:space:]]|\\$).*/\\2/p" | tail -n 1)\nif [ -z "${real_ver}" ]; then\n    printf "dkrails: error: could not extract the installed Rails version from \\"gem install rails -v %s\\" output\\n" "${ver}" >&2\n    exit 1\nfi\nprintf "dkrails: using Rails version %s for rails new\\n" "${real_ver}"\nexec rails "_${real_ver}_" new "$@"\n'
}

@test "assert_array_equals reports full expected and actual arrays on mismatch" {
    local expected=(
        alpha
        "two words"
        gamma
    )
    local actual=(
        alpha
        different
        gamma
        extra
    )

    run assert_array_equals actual expected

    assert_failure
    assert_output --partial "-- arrays differ --"
    assert_output --partial "expected : ([0]=alpha [1]=two\\ words [2]=gamma)"
    assert_output --partial "actual   : ([0]=alpha [1]=different [2]=gamma [3]=extra)"
}

@test "dkrails_build_image invokes docker build with the default build context" {
    local expected_call=(
        build
        --build-arg
        DKRAILS_RUBY_VERSION=3.3.7
        --build-arg
        DKRAILS_RUBY_VERSION_SUFFIX=
        -t
        dkrails-sample_app:3.3.7
        -f
        .dkrails/Dockerfile
        .dkrails/build_context
    )

    install_docker_stub

    dkrails_build_image

    assert [ -d ".dkrails/build_context" ]
    assert_equal "$DKRAILS_TEST_CALL_COUNT" "1"
    assert_recorded_call_equals 1 expected_call
}

@test "dkrails_build_image passes the Ruby version suffix to docker build" {
    local expected_call=(
        build
        --build-arg
        DKRAILS_RUBY_VERSION=3.3.7
        --build-arg
        DKRAILS_RUBY_VERSION_SUFFIX=-bookworm
        -t
        dkrails-sample_app:3.3.7-bookworm
        -f
        .dkrails/Dockerfile
        .dkrails/build_context
    )

    install_docker_stub

    DKRAILS_RUBY_VERSION_SUFFIX="-bookworm"
    _DKRAILS_IMAGE_NAME="dkrails-sample_app:3.3.7-bookworm"
    dkrails_build_image

    assert [ -d ".dkrails/build_context" ]
    assert_equal "$DKRAILS_TEST_CALL_COUNT" "1"
    assert_recorded_call_equals 1 expected_call
}

@test "dkrails_build_image passes the configured build context to docker build" {
    local expected_call=(
        build
        --build-arg
        DKRAILS_RUBY_VERSION=3.3.7
        --build-arg
        DKRAILS_RUBY_VERSION_SUFFIX=
        -t
        dkrails-sample_app:3.3.7
        -f
        .dkrails/Dockerfile
        custom/build_context
    )

    install_docker_stub

    DKRAILS_BUILD_CONTEXT="custom/build_context"
    dkrails_build_image

    assert [ -d "custom/build_context" ]
    assert_equal "$DKRAILS_TEST_CALL_COUNT" "1"
    assert_recorded_call_equals 1 expected_call
}

@test "dkrails_docker_compose generates the port override before running and preserves compose arguments" {
    local expected_call=(
        DKRAILS_RUBY_VERSION=3.3.7
        DKRAILS_PROJECT_NAME=sample_app
        _DKRAILS_SCRIPT_DIR=/opt/dkrails/bin
        _DKRAILS_GEM_HOME=/gem-home
        _DKRAILS_VOLUME_NAME=dkrails-gem_home-4.0.3
        _DKRAILS_VAR_DIR=.dkrails/var
        _DKRAILS_IMAGE_NAME=dkrails-sample_app:3.3.7
        "_DKRAILS_CONTAINER_USER=$(id -u):$(id -g)"
        docker compose
        -p
        sample_app
        -f
        /opt/dkrails/bin/../share/compose.base.yaml
        -f
        /opt/dkrails/bin/../share/compose.mode-normal.yaml
        -f
        .dkrails/var/compose.override.yaml
        -f
        .dkrails/compose.yaml
        up
        rails-app
        --detach
    )

    install_generate_compose_override_stub
    install_env_stub

    dkrails_docker_compose up rails-app --detach

    assert_equal "$DKRAILS_TEST_GENERATE_OVERRIDE_CALLS" "1"
    assert_equal "$DKRAILS_TEST_GENERATE_COUNT_AT_ENV" "1"
    assert_equal "$DKRAILS_TEST_CALL_COUNT" "1"
    assert_recorded_call_equals 1 expected_call
}

@test "dkrails_exec_docker_run builds port flags before exec and preserves command arguments without TTY" {
    local expected_call=(
        docker
        run
        -i
        --rm
        --user
        "$(id -u):$(id -g)"
        -p
        3000:3000
        -p
        1234:1234
        -v
        dkrails-gem_home-4.0.3:/gem-home
        --env
        GEM_HOME=/gem-home
        -v
        /opt/dkrails/bin/../share/entrypoint:/dkrails-entrypoint:ro,z
        --entrypoint
        /dkrails-entrypoint
        -v
        "$PWD:/x"
        -w
        /x
        --env
        HOME=/x/.dkrails/var/home
        --env
        XDG_CACHE_HOME=/x/.dkrails/var/cache
        --env
        XDG_CONFIG_HOME=/x/.dkrails/var/config
        --env
        XDG_DATA_HOME=/x/.dkrails/var/share
        --env
        XDG_STATE_HOME=/x/.dkrails/var/state
        dkrails-sample_app:3.3.7
        bundle
        exec
        rake
        test
    )

    install_build_ports_args_stub
    install_exec_stub
    DKRAILS_TEST_STUB_PORTS_ARGS="-p 3000:3000 -p 1234:1234"

    dkrails_exec_docker_run bundle exec rake test >/dev/null

    assert_equal "$DKRAILS_TEST_BUILD_PORTS_CALLS" "1"
    assert_equal "$DKRAILS_TEST_BUILD_PORTS_COUNT_AT_EXEC" "1"
    assert_equal "$DKRAILS_TEST_CALL_COUNT" "1"
    assert_recorded_call_equals 1 expected_call
}

@test "dkrails_exec_docker_run adds a TTY flag when STDOUT is a TTY" {
    local expected_call=(
        docker
        run
        -i
        -t
        --rm
        --user
        "$(id -u):$(id -g)"
        -p
        3000:3000
        -v
        dkrails-gem_home-4.0.3:/gem-home
        --env
        GEM_HOME=/gem-home
        -v
        /opt/dkrails/bin/../share/entrypoint:/dkrails-entrypoint:ro,z
        --entrypoint
        /dkrails-entrypoint
        -v
        "$PWD:/x"
        -w
        /x
        --env
        HOME=/x/.dkrails/var/home
        --env
        XDG_CACHE_HOME=/x/.dkrails/var/cache
        --env
        XDG_CONFIG_HOME=/x/.dkrails/var/config
        --env
        XDG_DATA_HOME=/x/.dkrails/var/share
        --env
        XDG_STATE_HOME=/x/.dkrails/var/state
        dkrails-sample_app:3.3.7
        bin/rails
        -v
    )

    install_build_ports_args_stub
    install_exec_stub
    install_stdout_is_tty_stub
    DKRAILS_TEST_STUB_PORTS_ARGS="-p 3000:3000"

    dkrails_exec_docker_run bin/rails -v

    assert_equal "$DKRAILS_TEST_BUILD_PORTS_CALLS" "1"
    assert_equal "$DKRAILS_TEST_BUILD_PORTS_COUNT_AT_EXEC" "1"
    assert_equal "$DKRAILS_TEST_CALL_COUNT" "1"
    assert_recorded_call_equals 1 expected_call
}

@test "dkrails_exec_docker_run omits port flags when no ports are built" {
    local expected_call=(
        docker
        run
        -i
        --rm
        --user
        "$(id -u):$(id -g)"
        -v
        dkrails-gem_home-4.0.3:/gem-home
        --env
        GEM_HOME=/gem-home
        -v
        /opt/dkrails/bin/../share/entrypoint:/dkrails-entrypoint:ro,z
        --entrypoint
        /dkrails-entrypoint
        -v
        "$PWD:/x"
        -w
        /x
        --env
        HOME=/x/.dkrails/var/home
        --env
        XDG_CACHE_HOME=/x/.dkrails/var/cache
        --env
        XDG_CONFIG_HOME=/x/.dkrails/var/config
        --env
        XDG_DATA_HOME=/x/.dkrails/var/share
        --env
        XDG_STATE_HOME=/x/.dkrails/var/state
        dkrails-sample_app:3.3.7
        ruby
        -v
    )

    install_build_ports_args_stub
    install_exec_stub
    DKRAILS_TEST_STUB_PORTS_ARGS=""

    dkrails_exec_docker_run ruby -v >/dev/null

    assert_equal "$DKRAILS_TEST_CALL_COUNT" "1"
    assert_recorded_call_equals 1 expected_call
}

@test "dkrails_exec_docker_run uses rootless docker run mode arguments" {
    local expected_call=(
        docker
        run
        -i
        --rm
        --user
        0:0
        --env
        BUNDLE_SILENCE_ROOT_WARNING=1
        -v
        dkrails-gem_home-4.0.3:/gem-home
        --env
        GEM_HOME=/gem-home
        -v
        /opt/dkrails/bin/../share/entrypoint:/dkrails-entrypoint:ro,z
        --entrypoint
        /dkrails-entrypoint
        -v
        "$PWD:/x"
        -w
        /x
        --env
        HOME=/x/.dkrails/var/home
        --env
        XDG_CACHE_HOME=/x/.dkrails/var/cache
        --env
        XDG_CONFIG_HOME=/x/.dkrails/var/config
        --env
        XDG_DATA_HOME=/x/.dkrails/var/share
        --env
        XDG_STATE_HOME=/x/.dkrails/var/state
        dkrails-sample_app:3.3.7
        ruby
        -v
    )

    install_build_ports_args_stub
    install_exec_stub
    _DKRAILS_DOCKER_MODE="rootless"
    _DKRAILS_CONTAINER_USER="0:0"
    _DKRAILS_DOCKER_RUN_MODE_ARGS="--user ${_DKRAILS_CONTAINER_USER} --env BUNDLE_SILENCE_ROOT_WARNING=1"
    _DKRAILS_MODE_COMPOSE_FILE="/opt/dkrails/bin/../share/compose.mode-${_DKRAILS_DOCKER_MODE}.yaml"

    dkrails_exec_docker_run ruby -v >/dev/null

    assert_equal "$DKRAILS_TEST_CALL_COUNT" "1"
    assert_recorded_call_equals 1 expected_call
}

@test "dkrails_docker_run_rails_new expands the Rails requirement and preserves rails new arguments without TTY" {
    local expected_call=(
        run
        -i
        --rm
        --user
        "$(id -u):$(id -g)"
        -v
        dkrails-gem_home-4.0.3:/gem-home
        --env
        GEM_HOME=/gem-home
        -v
        /opt/dkrails/bin/../share/entrypoint:/dkrails-entrypoint:ro,z
        --entrypoint
        /dkrails-entrypoint
        -v
        "$PWD:/x"
        -w
        /x
        --tmpfs
        /home/dkrails
        --env
        HOME=/home/dkrails
        ruby:3.4.1
        sh
        -c
        "$DKRAILS_TEST_RAILS_NEW_SCRIPT"
        --
        "~> 8.0.2.0"
        blog
        --skip-bundle
        --css
        tailwind
    )

    install_docker_stub

    _DKRAILS_IMAGE_NAME="ruby:3.4.1"
    dkrails_docker_run_rails_new 8.0.2 blog --skip-bundle --css tailwind >/dev/null

    assert_equal "$DKRAILS_TEST_CALL_COUNT" "1"
    assert_recorded_call_equals 1 expected_call
}

@test "dkrails_docker_run_rails_new reports the expanded Rails requirement" {
    install_docker_stub

    _DKRAILS_IMAGE_NAME="ruby:3.4.1"
    run dkrails_docker_run_rails_new 8.1 blog

    assert_success
    assert_output --partial 'dkrails: using Rails version requirement "~> 8.1.0" for "8.1"'
}

@test "dkrails_docker_run_rails_new adds a TTY flag and preserves explicit Rails requirements" {
    local expected_call=(
        run
        -i
        -t
        --rm
        --user
        "$(id -u):$(id -g)"
        -v
        dkrails-gem_home-4.0.3:/gem-home
        --env
        GEM_HOME=/gem-home
        -v
        /opt/dkrails/bin/../share/entrypoint:/dkrails-entrypoint:ro,z
        --entrypoint
        /dkrails-entrypoint
        -v
        "$PWD:/x"
        -w
        /x
        --tmpfs
        /home/dkrails
        --env
        HOME=/home/dkrails
        ruby:3.4.1
        sh
        -c
        "$DKRAILS_TEST_RAILS_NEW_SCRIPT"
        --
        "= 8.1"
        store
    )

    install_docker_stub
    install_stdout_is_tty_stub

    _DKRAILS_IMAGE_NAME="ruby:3.4.1"
    dkrails_docker_run_rails_new '= 8.1' store

    assert_equal "$DKRAILS_TEST_CALL_COUNT" "1"
    assert_recorded_call_equals 1 expected_call
}

@test "dkrails_exec_docker_run_init preserves init arguments without TTY" {
    local expected_call=(
        docker
        run
        -i
        --rm
        --user
        "$(id -u):$(id -g)"
        -v
        dkrails-gem_home-4.0.3:/gem-home
        --env
        GEM_HOME=/gem-home
        -v
        /opt/dkrails/bin/../share/entrypoint:/dkrails-entrypoint:ro,z
        --entrypoint
        /dkrails-entrypoint
        -v
        /opt/dkrails/bin/../lib:/dkrails/lib:ro,z
        -v
        "$PWD:/x"
        -w
        /x
        --tmpfs
        /home/dkrails
        --env
        HOME=/home/dkrails
        ruby:3.4.1
        sh
        -c
        'gem install --conservative thor activesupport && ruby /dkrails/lib/dkrails.rb init "$@"'
        --
        -d
        mysql
    )

    install_exec_stub

    _DKRAILS_IMAGE_NAME="ruby:3.4.1"
    dkrails_exec_docker_run_init -d mysql

    assert_equal "$DKRAILS_TEST_CALL_COUNT" "1"
    assert_recorded_call_equals 1 expected_call
}

@test "dkrails_exec_docker_run_init adds a TTY flag when STDOUT is a TTY" {
    local expected_call=(
        docker
        run
        -i
        -t
        --rm
        --user
        "$(id -u):$(id -g)"
        -v
        dkrails-gem_home-4.0.3:/gem-home
        --env
        GEM_HOME=/gem-home
        -v
        /opt/dkrails/bin/../share/entrypoint:/dkrails-entrypoint:ro,z
        --entrypoint
        /dkrails-entrypoint
        -v
        /opt/dkrails/bin/../lib:/dkrails/lib:ro,z
        -v
        "$PWD:/x"
        -w
        /x
        --tmpfs
        /home/dkrails
        --env
        HOME=/home/dkrails
        ruby:3.4.1
        sh
        -c
        'gem install --conservative thor activesupport && ruby /dkrails/lib/dkrails.rb init "$@"'
        --
        -d
        mysql
    )

    install_exec_stub
    install_stdout_is_tty_stub

    _DKRAILS_IMAGE_NAME="ruby:3.4.1"
    dkrails_exec_docker_run_init -d mysql

    assert_equal "$DKRAILS_TEST_CALL_COUNT" "1"
    assert_recorded_call_equals 1 expected_call
}
