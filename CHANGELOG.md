# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]


## [2.0.0] - 2026-08-24

Initial public release of DkRails.

### Added

- A Docker-based command suite for creating Rails applications, initializing projects, running commands in a single container, operating Compose environments, and applying custom Dockerfile changes.
- Three complementary workflows: application generation only, development with a single Rails container, and multi-container development with Docker Compose.
- `dkrails-init` generation of project configuration, Dockerfile, and Compose files, with presets for SQLite3, PostgreSQL, MySQL, Trilogy, and MariaDB variants.
- Built-in Selenium support for system tests, including automatic configuration of `test/application_system_test_case.rb` when present.
- Layered system, user, project, and project-local configuration, with environment-variable overrides and `:AUTO` for restoring automatic resolution.
- Ruby image resolution from `.ruby-version`, optional image-tag suffixes, and automatic expansion of plain Rails versions into pessimistic RubyGems requirements for new applications.
- Optional project-specific Rails images with a dedicated build context and `dkrails-apply-dockerfile` for rebuilding and refreshing an existing Compose Rails container.
- Shared `GEM_HOME` volumes separated by host UID/GID, Ruby version, and ABI suffix, with configurable permission initialization for non-rootless Docker modes.
- Automatic detection and handling of Docker rootless mode and rootful Docker with or without user namespace remapping, preserving host-side file ownership.
- Project-local `HOME` and XDG runtime directories under `.dkrails/var/`, keeping tool caches and configuration out of the host account.
- Security-conscious defaults, including loopback-only published ports, a minimal default build context, a restricted volume-initialization helper, and opt-in host-gateway naming.
- Shell aliases for common Rails invocations.
