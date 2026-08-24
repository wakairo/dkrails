#!/usr/bin/env bats

load ../bats/test_helper.bash

default_ruby_version=4.0

# Resolves identifiers shared by per-test setup and file-level cleanup.
#
# Globals:
#   BATS_RUN_TMPDIR - Read. Provides the unique Bats run directory name.
#   run_id - Modified. Lowercase identifier for the current Bats run.
#   gem_home_abi - Modified. ABI suffix used to find this run's GEM_HOME volume.
resolve_e2e_run_identifiers() {
    run_id=${BATS_RUN_TMPDIR##*/}
    run_id=$(printf '%s' "$run_id" | tr '[:upper:]' '[:lower:]')
    gem_home_abi="e2e-${run_id}"
}

setup() {
    repo_root=$(project_root)
    ruby_version=${DKRAILS_E2E_RUBY_VERSION:-$default_ruby_version}
    rails_version=${DKRAILS_E2E_RAILS_VERSION:-8.1}
    resolve_e2e_run_identifiers
    project_dir=
    project_name=
    image_name=
}

# Changes to the specified directory or reports a Bats failure.
#
# Arguments:
#   $1 - Directory to enter.
# Returns:
#   0: The working directory was changed.
#   1: "cd" failed and "fail" reported the target directory.
enter_directory_or_fail() {
    local directory=$1

    if ! cd -- "$directory"; then
        fail "could not enter directory: $directory"
    fi
}

report_cleanup_failure() {
    local message=$1
    local command_output=$2

    printf 'dkrails E2E: cleanup error: %s\n' "$message" >&2
    if [[ -n $command_output ]]; then
        printf '%s\n' "$command_output" >&2
    fi
}

cleanup_compose_project() (
    enter_directory_or_fail "$project_dir" || return

    _DKRAILS_SCRIPT_DIR="$repo_root/bin"
    # shellcheck source=lib/dkrails.sh
    source "$repo_root/lib/dkrails.sh"
    dkrails_setup
    dkrails_resolve_docker_runtime
    dkrails_resolve_image

    # Use the internal runner because dkrails-compose ensures the image and
    # GEM_HOME volume first, which could recreate resources during cleanup.
    # The actual external volume is removed separately; this value only
    # satisfies Compose interpolation while running down.
    _DKRAILS_VOLUME_NAME=dkrails-e2e-cleanup-placeholder
    dkrails_docker_compose down -v --remove-orphans
)

cleanup_database_preset() {
    local cleanup_output
    local cleanup_status=0
    local image_ids

    if [[ -n $project_dir && -f $project_dir/.dkrails/compose.yaml ]]; then
        if ! cleanup_output=$(run_configured cleanup_compose_project 2>&1); then
            report_cleanup_failure "failed to remove Compose resources for project \"$project_name\"" "$cleanup_output"
            cleanup_status=1
        fi
    fi
    if [[ -n $image_name ]]; then
        if ! image_ids=$(docker image ls --quiet --no-trunc "$image_name" 2>&1); then
            report_cleanup_failure "failed to check image \"$image_name\"" "$image_ids"
            cleanup_status=1
        elif [[ -n $image_ids ]]; then
            if ! cleanup_output=$(docker image rm "$image_name" 2>&1); then
                report_cleanup_failure "failed to remove image \"$image_name\"" "$cleanup_output"
                cleanup_status=1
            fi
        fi
    fi

    project_dir=
    project_name=
    image_name=

    return "$cleanup_status"
}

teardown() {
    # Clean up the current preset if the test aborts before explicit cleanup.
    cleanup_database_preset
}

teardown_file() {
    local cleanup_output
    local cleanup_status=0
    local volume_name
    local volume_names

    resolve_e2e_run_identifiers
    if ! volume_names=$(docker volume ls --quiet 2>&1); then
        report_cleanup_failure "failed to list volumes for ABI \"$gem_home_abi\"" "$volume_names"
        return 1
    fi

    while IFS= read -r volume_name; do
        case $volume_name in
        dkrails-gem_home-*-"$gem_home_abi")
            if ! cleanup_output=$(docker volume rm "$volume_name" 2>&1); then
                report_cleanup_failure "failed to remove volume \"$volume_name\"" "$cleanup_output"
                cleanup_status=1
            fi
            ;;
        esac
    done <<<"$volume_names"

    return "$cleanup_status"
}

# Environment changes intentionally remain local to each invocation.
# shellcheck disable=SC2031
run_configured() (
    export XDG_CONFIG_HOME="$BATS_TEST_TMPDIR/config"
    export DKRAILS_SYS_CONF=/dev/null
    export DKRAILS_RUBY_VERSION="$ruby_version"
    export DKRAILS_RUBY_VERSION_SUFFIX=
    export DKRAILS_RUBY_VERSION_AT_NEW="$ruby_version"
    export DKRAILS_IMAGE_REPO=:AUTO
    export DKRAILS_GEM_HOME_ABI="$gem_home_abi"
    export DKRAILS_PORTS=
    export DKRAILS_PROJECT_NAME="$project_name"
    export DKRAILS_DOCKERFILE=.dkrails/Dockerfile
    export DKRAILS_BUILD_CONTEXT=.dkrails/build_context
    export DKRAILS_COMPOSE_FILE=.dkrails/compose.yaml

    "$@"
)

exercise_database_preset() {
    local database=$1
    local app_name="app_${database//-/_}"

    project_dir="$BATS_TEST_TMPDIR/$app_name"
    project_name="dkrails_e2e_${database//-/_}_${BATS_TEST_NUMBER}_${run_id}"
    image_name="dkrails-${project_name}:${ruby_version}"

    printf 'dkrails E2E [%s]: generating Rails application\n' "$database" >&3
    enter_directory_or_fail "$BATS_TEST_TMPDIR"
    run run_configured "$repo_root/bin/dkrails-new-plus" \
        "$rails_version" "$app_name" --database="$database"
    assert_success

    printf 'dkrails E2E [%s]: generating Rails scaffold and tests\n' "$database" >&3
    enter_directory_or_fail "$project_dir"
    run run_configured "$repo_root/bin/dkrails-run" \
        bin/rails generate scaffold Widget name:string --system-tests=true
    assert_success

    printf 'dkrails E2E [%s]: generating DkRails configuration\n' "$database" >&3
    run run_configured "$repo_root/bin/dkrails-init" --database="$database"
    assert_success

    printf 'dkrails E2E [%s]: starting Compose services\n' "$database" >&3
    run run_configured "$repo_root/bin/dkrails-compose" up -d --wait
    assert_success

    printf 'dkrails E2E [%s]: preparing development database\n' "$database" >&3
    run run_configured "$repo_root/bin/dkrails-cmpexe" bin/rails db:prepare
    assert_success

    printf 'dkrails E2E [%s]: preparing test database\n' "$database" >&3
    run run_configured "$repo_root/bin/dkrails-cmpexe" env RAILS_ENV=test bin/rails db:prepare
    assert_success

    printf 'dkrails E2E [%s]: running Rails tests\n' "$database" >&3
    run run_configured "$repo_root/bin/dkrails-cmpexe" bin/rails test
    assert_success
    assert_output --regexp '[1-9][0-9]* runs, [1-9][0-9]* assertions'

    printf 'dkrails E2E [%s]: running Rails system tests with Selenium\n' "$database" >&3
    run run_configured "$repo_root/bin/dkrails-cmpexe" bin/rails test:system
    assert_success
    assert_output --regexp '[1-9][0-9]* runs, [1-9][0-9]* assertions'
}

@test "selected supported database presets pass Rails and system tests" {
    local database
    local -a selected_databases
    local supported_database
    local supported
    local -a supported_databases

    run ruby -I"$repo_root/lib" -r dkrails -e 'puts DkRails::SUPPORTED_DATABASES.sort'
    assert_success
    supported_databases=("${lines[@]}")

    if [[ -n ${DKRAILS_E2E_DATABASES:-} ]]; then
        read -r -a selected_databases <<<"$DKRAILS_E2E_DATABASES"
    elif [[ -n ${DKRAILS_E2E_DATABASES+x} ]]; then
        fail "DKRAILS_E2E_DATABASES must not be empty"
    else
        selected_databases=("${supported_databases[@]}")
    fi

    for database in "${selected_databases[@]}"; do
        supported=false
        for supported_database in "${supported_databases[@]}"; do
            if [[ $database == "$supported_database" ]]; then
                supported=true
                break
            fi
        done
        if [[ $supported == false ]]; then
            fail "unsupported database preset in DKRAILS_E2E_DATABASES: $database"
        fi
    done

    for database in "${selected_databases[@]}"; do
        exercise_database_preset "$database"
        if ! cleanup_database_preset; then
            fail "cleanup failed for database preset: $database"
        fi
    done
}
