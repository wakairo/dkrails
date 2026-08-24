#!/usr/bin/env bats

load test_helper.bash

setup() {
    load_dkrails_library
    unset_dkrails_vars
}

auto_unset_config_vars=(
    DKRAILS_RUBY_VERSION
    DKRAILS_RUBY_VERSION_SUFFIX
    DKRAILS_RUBY_VERSION_AT_NEW
    DKRAILS_PORTS
    DKRAILS_PROJECT_NAME
    DKRAILS_DOCKERFILE
    DKRAILS_BUILD_CONTEXT
    DKRAILS_COMPOSE_FILE
    DKRAILS_GEM_HOME_ABI
    DKRAILS_IMAGE_REPO
    DKRAILS_VOLUME_INIT_IMAGE
)

@test "unsets every runtime configuration variable set to :AUTO" {
    local var

    for var in "${auto_unset_config_vars[@]}"; do
        printf -v "$var" "%s" ":AUTO"
    done

    dkrails_unset_auto_config_variables

    for var in "${auto_unset_config_vars[@]}"; do
        if [[ -v $var ]]; then
            fail "$var should be unset"
        fi
    done
}

@test "preserves normal literal values for every runtime configuration variable" {
    local var
    local value

    for var in "${auto_unset_config_vars[@]}"; do
        value="literal-${var}"
        printf -v "$var" "%s" "$value"
    done

    dkrails_unset_auto_config_variables

    for var in "${auto_unset_config_vars[@]}"; do
        value="literal-${var}"
        assert_equal "${!var}" "$value"
    done
}

@test "does not unset DKRAILS_SYS_CONF because it controls config loading" {
    DKRAILS_SYS_CONF=":AUTO"

    dkrails_unset_auto_config_variables

    assert_equal "$DKRAILS_SYS_CONF" ":AUTO"
}

@test "preserves explicit empty strings while unsetting auto config variables" {
    DKRAILS_PORTS=""

    dkrails_unset_auto_config_variables

    assert_equal "${DKRAILS_PORTS+set}" "set"
    assert_equal "$DKRAILS_PORTS" ""
}
