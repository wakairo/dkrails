# DkRails

DkRails is a toolset for testing and developing Ruby on Rails applications
without installing Rails or its dependencies on your local machine.
It leverages [Docker](https://www.docker.com/)
to create an isolated, containerized environment for your Rails projects.


## Why Use DkRails?

- **Clean Local Environment**: No need to install Rails or dependencies locally.
- **Quick Setup**: Start developing immediately once Docker is installed.
- **Consistent and Reproducible Environments**: Isolated containers prevent dependency conflicts, making it ideal for team collaboration.
- **Experiment Freely**: Safely test different Rails versions or configurations.


## Features

DkRails provides the following commands:

- **`dkrails-new`**: Creates a new Rails application as a wrapper around `rails new`.\
  **Usage**: `dkrails-new RAILS_VERSION APP_PATH [OPTIONS]`

- **`dkrails-new-plus`**: Performs the typical setup tasks for developing a new Rails application with DkRails in a single step.\
  **Usage**: `dkrails-new-plus RAILS_VERSION APP_PATH [OPTIONS]`

- **`dkrails-init`**: Generates a standard set of DkRails configuration files for an existing Rails application.\
  **Usage**: `dkrails-init [OPTIONS]`

- **`dkrails-run`**: Runs an arbitrary command inside a single Rails container with project-local runtime directories.\
  **Usage**: `dkrails-run COMMAND [ARG...]`

- **`dkrails-compose`**: Wraps `docker compose` to operate the project's Compose environment.\
  **Usage**: `dkrails-compose [GLOBAL_OPTIONS] COMMAND [COMMAND_OPTIONS]`

- **`dkrails-cmpexe`**: Runs an arbitrary command inside a Rails container in the project's Compose environment.\
  **Usage**: `dkrails-cmpexe COMMAND [ARG...]`

- **`dkrails-apply-dockerfile`**: Rebuilds the custom Rails image from the configured Dockerfile and, if a Compose `rails-app` container already exists, recreates it from the rebuilt image.\
  **Usage**: `dkrails-apply-dockerfile`

## Installation

### Prerequisites

DkRails requires the Docker CLI (`docker`). The generated Mode 3 configuration requires Docker Engine 25.0 or later and Docker Compose 2.20.2 or later (`docker compose`).
DkRails requires a POSIX-compatible host environment and Linux containers; native Windows shells and Windows containers are not supported.
DkRails is currently tested only with [Docker Engine](https://docs.docker.com/engine/install/). Docker Desktop and other environments that provide a Docker-compatible CLI may work, but are not tested.

Check the Docker CLI and, if you plan to use Mode 3, Docker Compose:

```sh
docker --version
docker compose version
```

DkRails runs `docker` without `sudo`, so your user must be able to use Docker directly. On Linux Docker Engine, either use [rootless mode](https://docs.docker.com/engine/security/rootless/) or follow Docker's [post-installation steps](https://docs.docker.com/engine/install/linux-postinstall/) to add your user to the `docker` group.

> **Warning:** Membership in the `docker` group grants root-level privileges on the host. Only add trusted users.

DkRails detects Docker rootless mode and user namespace remapping, and adjusts the container user so generated files and shared gem volumes remain owned by the host user. In user namespace remapping environments, DkRails disables remapping for Rails execution and volume initialization, but leaves other Compose services under the daemon's remapping policy; see [Docker User Namespace Remapping](#docker-user-namespace-remapping).

In non-rootless Docker modes, DkRails requires access to a helper image to initialize volume permissions (`busybox:latest` by default). If your environment restricts image pulls, set [`DKRAILS_VOLUME_INIT_IMAGE`](#dkrails_volume_init_image) to a trusted image available in your environment.

> **Note:** If Docker installation or security setup feels too heavy for your environment, you do not have to force it. [PmRails](https://github.com/wakairo/pmrails) provides a similar workflow built on Podman instead.

### Install DkRails

Download DkRails to your preferred location. For example:

```sh
mkdir -p ~/.var
cd ~/.var
git clone https://github.com/wakairo/dkrails.git
```

Add the `bin` directory to your system's PATH environment variable. For example, using bash:

```sh
echo 'export PATH="$HOME/.var/dkrails/bin:$PATH"' >> ~/.bashrc
exec $SHELL -l
```

### (Optional) Set Up Aliases

DkRails ships with a small `aliases` file that defines shorthand aliases for the most common invocations.
Sourcing it lets you replace commands like:

```sh
dkrails-cmpexe bin/rails console
```

with shorter ones like:

```sh
dkrails-crails console
```

To install the aliases, append the file to your shell's startup script and reload the shell. For bash:

```sh
cat ~/.var/dkrails/aliases >> ~/.bashrc
exec $SHELL -l
```

This adds the following aliases:

```sh
# dkrails aliases
alias dkrails-rrails='dkrails-run bin/rails'
alias dkrails-crails='dkrails-cmpexe bin/rails'
```


## Usage

DkRails has three primary modes:

1. **Create a new Rails application only** — runs `rails new` inside a container.
2. **Create and develop with a single Rails container** — runs day-to-day Rails commands with `dkrails-run`.
3. **Create and develop with Compose** — uses `.dkrails/compose.yaml` and `dkrails-compose` to operate a multi-container environment (Rails + database + Selenium, etc.).

These modes share the same building blocks and can be combined freely:

- A custom Rails container image (`.dkrails/Dockerfile`) can be used with or without a multi-container setup.
- A multi-container setup (`.dkrails/compose.yaml`) can be used with or without a custom image.
- `dkrails-init` generates both `Dockerfile` and `compose.yaml`, but you can keep only what you need.

### Rails Version Requirement for New Apps

Both `dkrails-new` and `dkrails-new-plus` install Rails from RubyGems and then run `rails new`.
A plain numeric version such as `8.1` expands to `'~> 8.1.0'`, meaning the latest compatible Rails 8.1.x release is installed to generate the application.
To opt out, pass an explicit RubyGems requirement, such as `'= 8.1.0'` to pin an exact version.

### 1. Create a New Rails Application Only

Use this mode when you only want to generate the application files and intend to run the application in another environment.
`dkrails-new` is a wrapper around `rails new`; it behaves almost the same as `rails new`.

Navigate to a temporary directory. For example:

```sh
mkdir -p ~/tmp
cd ~/tmp
```

Create a new Rails application, specifying the Rails version and any `rails new` options you need. For example:

```sh
dkrails-new 8.1 sample_app1 --database=postgresql
```

> **Note:** Numeric versions like `8.1` expand to `'~> 8.1.0'`. To pin the exact version, use `'= 8.1.0'` (see [details](#rails-version-requirement-for-new-apps)).

### 2. Create and Develop with a Single Rails Container

Use this mode when you plan to continue developing the application with DkRails using a single container that runs Rails directly.
Gems are installed inside a DkRails-managed gem store, so the application can be developed without relying on the host Ruby environment.

> **Note:** Mode 2 is intended primarily for SQLite-based development. If your application needs PostgreSQL, MySQL, MariaDB, Selenium, or other companion services, use [Mode 3: Create and Develop with Compose](#3-create-and-develop-with-compose) instead.

#### Create a New Rails Application Using `dkrails-new-plus`

Navigate to a temporary directory. For example:

```sh
mkdir -p ~/tmp
cd ~/tmp
```

Create a new Rails application with `dkrails-new-plus`:

```sh
dkrails-new-plus 8.1 sample_app2
```

> **Note:** Numeric versions like `8.1` expand to `'~> 8.1.0'`. To pin the exact version, use `'= 8.1.0'` (see [details](#rails-version-requirement-for-new-apps)).

When using this command, any `rails new` options can be specified after the application name.

`dkrails-new-plus` automatically performs the following tasks:

- Creates a new Rails application
- Adds `/.dkrails/var/` and `/.dkrails/config.local` to `.gitignore`

#### Run Rails Commands

Navigate to the application directory:

```sh
cd sample_app2
```

Use `dkrails-run` to run Rails commands. For example, to start the server:

```sh
dkrails-run bin/rails server -b 0.0.0.0
```

Then, open your web browser and navigate to `http://localhost:3000/`.

#### More Examples

```sh
# Run Bundler to install gems
dkrails-run bundle install

# Run database migrations
dkrails-run bin/rails db:migrate
# Or, with the alias:
dkrails-rrails db:migrate

# Open the Rails console
dkrails-run bin/rails console
# Or, with the alias:
dkrails-rrails console
```

> **Tip:** You can add a `.dkrails/Dockerfile` to customize the Rails container image used in this mode. Compose is not required to take advantage of a custom image — see [Custom Rails Container Image](#custom-rails-container-image).

### 3. Create and Develop with Compose

Use this mode when you want DkRails to spin up Rails together with a database, a Selenium browser, or other services as separate containers.

In this mode, think of the Compose environment as a long-lived workspace, not a one-shot container.
You usually bring it up once, run many `exec` commands while it is running, stop it when you want to pause, start it again when you return, and finally tear it down when you are done.

One important rule follows from that model: once you are working with Compose, run your day-to-day Rails commands through `dkrails-cmpexe ...`, not `dkrails-run`.
`dkrails-run` starts an isolated container and cannot talk to the database, Selenium, or other services managed by Compose.

#### Prepare the Project

First, create a new Rails application. For example:

```sh
mkdir -p ~/tmp
cd ~/tmp
dkrails-new-plus 8.1 sample_app3 --database=postgresql
```

> **Note:** Numeric versions like `8.1` expand to `'~> 8.1.0'`. To pin the exact version, use `'= 8.1.0'` (see [details](#rails-version-requirement-for-new-apps)).

Then move into the new application directory and generate the DkRails setting files:

```sh
cd sample_app3
dkrails-init --database=postgresql
```

When `--database` is given, `dkrails-init` writes a `compose.yaml` that includes a matching database service.
Supported values are `sqlite3` (default), `postgresql`, `mysql`, `trilogy`, `mariadb-mysql`, and `mariadb-trilogy`.

`dkrails-init` creates `.dkrails/config`, `.dkrails/Dockerfile`, and `.dkrails/compose.yaml`.
These files can be used independently or together — see [Configuration](#configuration) for details.
It also patches `test/application_system_test_case.rb` (when present) so that system tests can drive the Selenium container provided by Compose.

> **Tip:** `dkrails-init` is safe to run multiple times. If configuration files already exist, it preserves your custom edits and writes the newly generated versions to files with a `.dkrails-init` suffix instead.

> **Tip:** A `.dkrails/Dockerfile` is optional in this mode as well. If you only have a `.dkrails/compose.yaml`, DkRails uses an upstream `ruby` image instead of building a project-specific image.

#### Run the Environment Day to Day

The usual workflow is:

1. Bring the environment up with `dkrails-compose up -d --wait`.
2. Do your work with `dkrails-cmpexe ...` while it is running.
3. Pause it with `dkrails-compose stop` when you want to come back later.
4. Resume it with `dkrails-compose start --wait`.
5. Remove it with `dkrails-compose down` when you are done.

Start with:

```sh
dkrails-compose up -d --wait
```

Use `up` the first time you use the project, after changing `.dkrails/compose.yaml`, or whenever you are unsure what state the environment is in.
If the services do not exist yet, `up` creates them. If they already exist but are stopped, `up` starts them again.

Once the environment is running, do your work with `exec`:

```sh
dkrails-cmpexe bundle install
dkrails-cmpexe bin/rails db:migrate
dkrails-cmpexe bin/rails console
dkrails-cmpexe bin/rails server
```

If you use the aliases, the last three commands become:

```sh
dkrails-crails db:migrate
dkrails-crails console
dkrails-crails server
```

To set environment variables for a single command reliably, run it through `env`. For example, to run database migrations for the test environment:

```sh
dkrails-cmpexe env RAILS_ENV=test bin/rails db:migrate
```

> **Note:** DkRails-generated Compose configurations that include a database service set the `DATABASE_URL` environment variable. Because Rails does not create the test database alongside the development database when `DATABASE_URL` is set, you must create it explicitly when needed:
>
> ```sh
> dkrails-cmpexe env RAILS_ENV=test bin/rails db:create
> ```

If you start the Rails server, open `http://localhost:3000/` in your browser.

When you want to pause work without deleting the environment, run:

```sh
dkrails-compose stop
```

When you return, resume that stopped environment with:

```sh
dkrails-compose start --wait
```

Use `start` when you simply want to continue a previously stopped environment as-is.
If you changed `.dkrails/compose.yaml`, use `dkrails-compose up -d --wait` instead so Compose can reconcile the environment with the current configuration.

When you are truly finished and want to remove the Compose-managed containers and network, run:

```sh
dkrails-compose down
```

Named volumes are kept by default, so database data is preserved across normal `down` / `up` cycles.
To remove the volumes too and fully wipe the database data, run:

```sh
dkrails-compose down -v
```

#### Reference: Compose State Transitions

The following diagram shows the basic lifecycle of a Compose environment:

![Compose state transitions](images/compose_states.svg)

Practical points:

- `up` is the general-purpose "make it match the current configuration" command. It brings the environment to **Running** from either **Base (Not created)** or **Stopped**, and is also safe to run when the environment is already **Running**.
- `start` is narrower: it only resumes an already-created stopped environment and never recreates it from scratch. When the configuration has not changed, pairing `stop` with `start` is the fastest way to pause and resume work, since `stop` leaves containers in place rather than deleting them.
- `down` tears the environment back down to **Base (Not created)** by removing the Compose-managed containers and network. Named volumes survive unless you also pass `-v`, so database data is preserved across a normal teardown.


## Configuration

DkRails is configured through a combination of:

1. **Configuration files** — `config` files at multiple scopes.
2. **Environment variables set by the caller** — override anything set by configuration files.
3. **A custom `Dockerfile`** at `.dkrails/Dockerfile` (optional) — controls the Rails container image.
4. **A custom `compose.yaml`** at `.dkrails/compose.yaml` (optional) — describes the multi-container environment.

### Configuration Files

DkRails sources configuration files from four scopes. Files that do not exist or are unreadable are silently skipped, and later scopes override earlier ones:

| Scope         | Path                                                      | Typical Use                                              |
| ------------- | --------------------------------------------------------- | -------------------------------------------------------- |
| System        | `/etc/dkrails/config` (override path: `DKRAILS_SYS_CONF`) | Defaults set by a system administrator.                  |
| User          | `${XDG_CONFIG_HOME:-${HOME}/.config}/dkrails/config`      | Defaults specific to your user account on this machine.  |
| Project       | `./.dkrails/config`                                       | Project-shared settings (commit this file).              |
| Project-local | `./.dkrails/config.local`                                 | Per-developer overrides for this project (gitignored).   |

> **Tip:** To use a system config path other than `/etc/dkrails/config`, set the `DKRAILS_SYS_CONF` environment variable (for example, `export DKRAILS_SYS_CONF="/usr/local/etc/dkrails/config"`). This is useful on hosts where `/etc/` is read-only or unavailable, such as some immutable distributions.

> **Note:** `dkrails-new-plus` adds both `/.dkrails/var/` and `/.dkrails/config.local` to the project's `.gitignore`, so project-local overrides are not committed.

#### File Format

Each file is a POSIX shell script that is sourced by the DkRails entry point. Most commonly, you set `DKRAILS_*` variables. For example:

```sh
# .dkrails/config
DKRAILS_PORTS="127.0.0.1:3000:3000 127.0.0.1:5000:5000"
DKRAILS_RUBY_VERSION_AT_NEW="3.4.8"
```

> **Warning:** Configuration files are sourced directly in the current shell. Only place trusted content, such as variable settings, in them.

### Configuration Environment Variables

The variables below can be set in a configuration file, exported in your shell, or passed inline before a `dkrails-*` command (for example: `DKRAILS_PORTS=127.0.0.1:8080:3000 dkrails-run bin/rails server -b 0.0.0.0`).

#### `:AUTO`

Set a configuration variable to `:AUTO` to make DkRails treat it as unset, so the usual automatic resolution or default value applies. This is useful when a broader config sets a fixed value but one project should return to automatic behavior.

An empty string is different: `FOO=""` explicitly sets an empty string, while `FOO=":AUTO"` makes DkRails treat the setting as unset.

`DKRAILS_SYS_CONF` is the exception and does not support `:AUTO`, because it controls where configuration is loaded from.

Values beginning with `:` are reserved; currently only `:AUTO` is valid, and other reserved values cause an error.

#### `DKRAILS_RUBY_VERSION`

Selects the Ruby version used by `dkrails-run` and `dkrails-compose`. When unset, DkRails reads the version from `.ruby-version` in the project root; see [Ruby Version Resolution](#ruby-version-resolution) for the precise rules.

```sh
DKRAILS_RUBY_VERSION="3.3.7"
```

#### `DKRAILS_RUBY_VERSION_SUFFIX`

Appends an optional suffix fragment to the Ruby image tag used by `dkrails-run` and `dkrails-compose`. The value must be empty or include its leading separator, such as `-bookworm` or `-slim-bookworm`.

```sh
DKRAILS_RUBY_VERSION_SUFFIX="-bookworm"
```

For example, `DKRAILS_RUBY_VERSION="3.3.7"` with `DKRAILS_RUBY_VERSION_SUFFIX="-bookworm"` selects `ruby:3.3.7-bookworm`. The default is an empty suffix.

#### `DKRAILS_RUBY_VERSION_AT_NEW`

Selects the Ruby version used to **generate** new Rails applications (`dkrails-new` and `dkrails-new-plus`). Defaults to `latest`. Use this to pin the generation environment to a specific Ruby release rather than relying on `latest`:

```sh
# Generate a new Rails 8.1 application using Ruby 3.4.8 instead of `latest`
DKRAILS_RUBY_VERSION_AT_NEW=3.4.8 dkrails-new-plus 8.1 sample_app
```

> **Note:** To ensure maximum stability during project generation, these commands always use the official upstream `ruby` image and intentionally ignore `DKRAILS_RUBY_VERSION_SUFFIX`.

#### `DKRAILS_PORTS`

Configures the port mappings published by `dkrails-run`, and by the `rails-app` service in `dkrails-compose`. Multiple mappings are separated by spaces.

By default, DkRails binds the published host port to the IPv4 loopback address, so Rails is reachable from the host but normally not from other machines:

```sh
DKRAILS_PORTS="127.0.0.1:3000:3000"
```

Common examples (used inline before a command):

```sh
# Publish container port 3000 on host port 3001, still local-only
DKRAILS_PORTS="127.0.0.1:3001:3000" dkrails-run bin/rails server -b 0.0.0.0

# Publish on a specific LAN address when another machine must connect
DKRAILS_PORTS="192.168.1.10:3001:3000" dkrails-run bin/rails server -b 0.0.0.0

# Run a command without publishing any ports
DKRAILS_PORTS= dkrails-run bin/brakeman
```

> **Warning:** Omitting the host IP, such as `3001:3000`, publishes on all host IP addresses. Prefer `127.0.0.1:` for local-only development, or an explicit host IP when remote access is intentionally needed.

For less common cases, Docker also supports port ranges (`127.0.0.1:1234-1236:1234-1236`), automatic host-port allocation (`127.0.0.1::3000`; bare `5000` allocates on all host IP addresses), and multiple mappings (`"127.0.0.1:3001:3000 127.0.0.1::5000"`). Check automatically assigned ports with `docker port <container>` while the container is running.

#### `DKRAILS_PROJECT_NAME`

Overrides the project name. DkRails uses it as the `docker compose` project name (`-p` flag) and as part of the project-specific image repository name. When unset, DkRails derives it from the basename of the current directory (lowercased, sanitized to lowercase alphanumerics and underscores, truncated to 16 characters).

> **Note:** Different directory names can result in the same project name after sanitization and 16-character truncation. If you work on multiple projects with similar directory names, set `DKRAILS_PROJECT_NAME` explicitly to avoid collisions in Compose resources and project-specific image names.

```sh
DKRAILS_PROJECT_NAME="sample_app"
```

#### `DKRAILS_DOCKERFILE`

Path to the project Dockerfile. Defaults to `.dkrails/Dockerfile`. When the file exists, `dkrails-run` and `dkrails-compose` build and use a project-specific image (`dkrails-${DKRAILS_PROJECT_NAME}`); when it does not, an upstream `ruby` image is used directly. See [Custom Rails Container Image](#custom-rails-container-image).

#### `DKRAILS_BUILD_CONTEXT`

Path to the directory passed to `docker build` as the build context. Defaults to `.dkrails/build_context`. Dockerfile `COPY` and `ADD` sources are resolved relative to this directory.

> **Warning:** Files placed in the build context are expected to be ordinary, version-controlled build inputs and must not contain secrets. It is recommended to keep credentials and other sensitive values outside the context.

#### `DKRAILS_COMPOSE_FILE`

Path to the project Compose configuration file. Defaults to `.dkrails/compose.yaml`. `dkrails-compose` requires this file to exist and exits with an error otherwise.

#### `DKRAILS_GEM_HOME_ABI`

Overrides the ABI suffix used for the shared `GEM_HOME` volume name.
This serves as an escape hatch for complex native-extension compatibility scenarios.
Most users should leave this unset.
For details, see [Automatic Gem Sharing](#automatic-gem-sharing).

#### `DKRAILS_VOLUME_INIT_IMAGE`

DkRails uses this image to initialize shared `GEM_HOME` volume permissions in non-rootless Docker modes.
The default is `busybox:latest`, a small helper image chosen to minimize what runs as root.
Most users should leave this unset.
If your environment restricts image pulls, set it to an allowed image, such as `ruby:latest`.
The image must provide `/bin/sh`, `chmod`, and `chown`.

> **Warning:** In non-rootless Docker modes, this helper image runs as container root to initialize volume ownership. DkRails heavily sandboxes that container (no network, read-only root filesystem, no new privileges, and only the `CHOWN` capability), but `DKRAILS_VOLUME_INIT_IMAGE` should still be an image you trust. To avoid this root-level execution, use Docker rootless mode or [PmRails](https://github.com/wakairo/pmrails) based on Podman, which is rootless by default.

### Custom Rails Container Image

If `.dkrails/Dockerfile` exists, `dkrails-run` (and the `rails-app` service in `dkrails-compose`) builds and uses a project-specific image named `dkrails-${DKRAILS_PROJECT_NAME}:${DKRAILS_RUBY_VERSION}${DKRAILS_RUBY_VERSION_SUFFIX}` instead of the upstream `ruby` image. This lets you preinstall system packages, native build tools, or other dependencies that your Rails application needs.

`dkrails-init` generates a sensible Dockerfile that matches the database engine selected via `--database`. The generated Dockerfile receives both `DKRAILS_RUBY_VERSION` and `DKRAILS_RUBY_VERSION_SUFFIX` as build arguments and uses them in `FROM ruby:${DKRAILS_RUBY_VERSION}${DKRAILS_RUBY_VERSION_SUFFIX}`. You can also write your own from scratch.

By default, DkRails uses only `.dkrails/build_context/` as the build context, not the Rails project root. Put files required by `COPY` or `ADD` in that directory, or set `DKRAILS_BUILD_CONTEXT` to another directory when necessary. Set it to `.` only when you intentionally want the entire project tree available to the build. Note that `.dkrails/var/` may contain credentials or cached data (see [Managing the `.dkrails` Directory](#dkrails--local-directory-and-in-container-environment-variables)); exclude it (and other sensitive files) via `.dockerignore` if you do.

A custom Dockerfile is optional in both Mode 2 and Mode 3. In Mode 2 it lets you customize the single Rails container without Compose.

After changing the Dockerfile or its build context, apply the changes with:

```sh
dkrails-apply-dockerfile
```

This rebuilds the image, making it available to subsequent `dkrails-run` commands. If a Compose `rails-app` container already exists, DkRails also recreates it from the rebuilt image and brings the Compose environment up.

### Custom Compose Configuration

If `.dkrails/compose.yaml` exists, `dkrails-compose` layers it on top of DkRails internal Compose files and an auto-generated overlay (which carries the `DKRAILS_PORTS` mapping for the `rails-app` service). The merge order, with later files overriding earlier ones, is:

1. DkRails-internal base (`share/compose.base.yaml`).
2. Docker-mode-specific override (`share/compose.mode-*.yaml`; one of `normal`, `userns-remap`, or `rootless` is selected at runtime based on the detected Docker mode).
3. Auto-generated overlay.
4. Your `.dkrails/compose.yaml`.

`dkrails-init` generates a `compose.yaml` that includes a service for the chosen database (SQLite3 needs none) and a Selenium service for system tests. You can customize or replace this file, subject to the requirements below.

> **Important:** Do not use relative host paths (e.g., `./log`) in this file, because Compose resolves them relative to the first file (DkRails' internal base Compose file). Instead, use paths that resolve to absolute paths after variable interpolation. For paths within the current project, prefix the path with `${PWD}` (e.g., `${PWD}/log`).

> **Important:** When modifying or replacing this file, **you must use `rails-app` as the service name for your Rails container**. DkRails internal commands and auto-generated configurations explicitly rely on this exact service name to function correctly.

> **Note:** Completely overriding the `volumes` or `environment` settings of the `rails-app` service (rather than appending to them) will break automatic gem sharing. If you need to customize these, review `share/compose.base.yaml` to ensure you preserve the required DkRails internal mappings.

## `.dkrails` — Local Directory and In-Container Environment Variables

DkRails keeps project-specific runtime files such as caches, configs, and state
inside a project-local directory named `.dkrails/var/`.
Installed gems are managed separately in Docker named volumes; see [Automatic Gem Sharing](#automatic-gem-sharing).
DkRails sets environment variables to direct the containerized process to use these paths.
This design keeps your host user account clean while keeping project-local state easy to reset.

The following table shows how environment variables are mapped to project-local directories:

| Environment Variable (Container) |  Project Path (Repo Root) | Purpose                                            |
| -------------------------------- | ------------------------: | -------------------------------------------------- |
| `HOME`                           |       `.dkrails/var/home` | Process HOME — where tools write dotfiles          |
| `XDG_CACHE_HOME`                 |      `.dkrails/var/cache` | Tool caches                                        |
| `XDG_CONFIG_HOME`                |     `.dkrails/var/config` | Per-user configuration files                       |
| `XDG_DATA_HOME`                  |      `.dkrails/var/share` | Optional data files used by some tools             |
| `XDG_STATE_HOME`                 |      `.dkrails/var/state` | Optional state files used by some tools            |

### Benefits of this Design

- **Cleanliness:** Keeps the host user's `~/.gem`, `~/.bundle`, and other personal files untouched.
- **Isolation:** Makes project state local and easy to reset.

### Managing the `.dkrails` Directory

- **Git:** Do not commit `.dkrails/var/` to source control. `dkrails-new-plus` adds it to `.gitignore` automatically.
- **Reset:** `.dkrails/var/` is safe to remove. If you encounter issues with project-local caches, configs, or state, run `rm -rf .dkrails/var` and then rerun your usual DkRails command.
- **Security:** In multi-user environments, ensure `.dkrails/` is readable only by your user (e.g., `chmod -R go-rwx .dkrails`), as it may contain credentials or cached data.


## Handling Sensitive Information

DkRails does not provide a secret store. The following are practical development guidelines, not a complete security model. Use least-privileged development credentials and never commit, print, or log plaintext secrets.

### Prefer Short-Lived, Identity-Based Credentials

When supported, use identity federation or SSO instead of storing long-lived access keys.

For example, install AWS CLI v2 in the Rails image and configure an IAM Identity Center profile ahead of time. Then sign in from the container:

```sh
dkrails-cmpexe aws sso login --profile my-dev
```

Add `AWS_PROFILE: my-dev` to the `environment` block of the `rails-app` service in `.dkrails/compose.yaml` so Rails selects that profile automatically. The AWS SDK for Ruby can then resolve temporary credentials without embedding keys in application code:

```ruby
s3 = Aws::S3::Client.new(region: "ap-northeast-1")
```

> **Note:** SSO still caches sensitive tokens under `.dkrails/var/home/.aws/sso/cache`. Protect that directory, use a least-privileged development profile, and run `dkrails-cmpexe aws sso logout` when appropriate. See the [AWS SDK for Ruby authentication guide](https://docs.aws.amazon.com/sdk-for-ruby/v3/developer-guide/credentials.html).

### Prefer File-Based Compose Secrets

For Mode 3, [Compose secrets](https://compose-spec.github.io/compose-spec/09-secrets.html) keep values out of the image and container environment. Each secret is made available as a read-only file only to services that explicitly request it.

```yaml
services:
  rails-app:
    environment:
      API_KEY_FILE: /run/secrets/api_key
    secrets:
    - api_key

secrets:
  api_key:
    file: "${XDG_CONFIG_HOME:-${HOME:?HOME is not set}/.config}/dkrails/projects/${DKRAILS_PROJECT_NAME}/secrets/api_key"
```

> **Note:** The secret's source file remains plaintext on the host. Compose secrets are not an encrypted store; they only limit which services can read the value.

Keep the source file outside the repository. Set its parent directory to mode `0700` and the file itself to mode `0600`. If access is denied on an SELinux system, see [SELinux Considerations](#selinux-considerations). Also, avoid putting secret values in command arguments or shell history.

Rails can read the value without placing it in the process environment:

```ruby
api_key = File.read(ENV.fetch("API_KEY_FILE")).chomp
```

### Use `env_file` Only When Required

If your production platform expects secrets as environment variables (for example, on Heroku), Mode 3 can mirror that locally with `env_file`. Keep the file outside the repository, set its parent directory to mode `0700`, and set the file itself to mode `0600`. Environment variables are more easily exposed through container inspection, diagnostics, or logs, so prefer file-based secrets when possible.

```yaml
services:
  rails-app:
    env_file:
    - "${XDG_CONFIG_HOME:-${HOME:?HOME is not set}/.config}/dkrails/projects/${DKRAILS_PROJECT_NAME}/rails-app.env"
```

To support both file-based development secrets and environment-based production configuration, fall back to a regular environment variable only if the `*_FILE` variable is unset. If `*_FILE` is set but the referenced file cannot be read, the application should fail immediately rather than silently use another value:

```ruby
def read_secret(name)
  path = ENV["#{name}_FILE"]
  path ? File.read(path).chomp : ENV.fetch(name)
end
```

### Use Project-Local Storage for Non-Sensitive Artifacts

When credentials are needed only to retrieve non-sensitive code or data, perform the retrieval on the host and store the result in `.dkrails/var/share/` or `.dkrails/var/home/`. The container can access it through `XDG_DATA_HOME` or `HOME`, without receiving the credentials themselves.

> **Warning:** Do not use `.dkrails/var/` as the primary location for long-lived secrets. Prefer a secrets directory outside the project. If temporary sensitive data must be placed under `.dkrails/var/`, restrict its permissions, exclude it from build contexts and backups, and remove it when no longer needed.

Confirm that `.gitignore` contains an entry for `.dkrails/var/`, and add one if necessary. Remember that `.gitignore` is not a security boundary.

### Additional Practices

#### Team Distribution

Never commit plaintext files that contain secrets, such as `.env` files. Use tools such as 1Password CLI, AWS Secrets Manager, or SOPS to retrieve or decrypt secrets locally instead of distributing them through ad hoc files or messages.

#### Local Emulators

Prefer emulators when real cloud access is unnecessary. Official local emulators are available for many major cloud services, so check the service's official tooling first. For AWS-compatible development, [Moto server mode](https://docs.getmoto.org/en/latest/docs/server_mode.html) is one unofficial option.

> **Warning:** Configure an explicit local endpoint and dummy credentials. Never expose real credentials to the emulator. Ensure that the application fails when the endpoint is missing instead of silently falling back to the real service.


## Automatic Gem Sharing

DkRails automatically stores installed gems in Docker named volumes mounted as `GEM_HOME`.
In normal use, you do not need to manage this yourself: repeated `bundle install` runs can be faster, and compatible projects avoid storing duplicate gem copies.

Installed gems are reused when both of these match:

1. The resolved Ruby version.
2. The `GEM_HOME` Application Binary Interface (ABI) suffix.

Volume names include your host UID/GID, such as `dkrails-gem_home-u1000-g1000-3.4.8`, so gem stores are separated by the user that owns them. When DkRails creates a new volume in non-rootless Docker modes, it initializes the volume permissions for that UID/GID using `DKRAILS_VOLUME_INIT_IMAGE`.

Volumes without an ABI suffix use the official Ruby image ABI. If you consistently use official Ruby images, this should work automatically.

When mixing different images or host platforms, the core rule is: **the same ABI suffix must guarantee native-extension compatibility.**

If `DKRAILS_GEM_HOME_ABI` is unset, DkRails automatically derives the ABI suffix from the image tag. It removes a leading numeric Ruby-version prefix and one optional following `-`, while leaving other text in place to avoid merging incompatible gem stores too aggressively. For example, `3.4.8-trixie` becomes `trixie`.

This means setting `DKRAILS_RUBY_VERSION_SUFFIX="-bookworm"` normally also gives the shared `GEM_HOME` volume the ABI suffix `bookworm`.

If this automatic derivation is incorrect for your use case, or if you need to manually split or merge gem stores, override it in a config file:

```sh
# .dkrails/config

# Use a specific ABI suffix.
DKRAILS_GEM_HOME_ABI="alpine3.22"

# Or use the suffixless official Ruby image ABI volume.
DKRAILS_GEM_HOME_ABI=""
```

Use `docker volume` to manage these gem stores. List them with `docker volume ls`; to reset one, remove its volume:

```sh
docker volume rm dkrails-gem_home-u1000-g1000-3.4.8-trixie
```

If the official Ruby image ABI changes for a Ruby version you already use, remove the suffixless volume for that Ruby version so gems with native extensions will be rebuilt.


## Ruby Version Resolution

DkRails determines which Ruby version to use based on the presence and content
of a `.ruby-version` file in the current directory.

### Commands That Read `.ruby-version`

The following commands read `.ruby-version` to determine the Ruby version:

- `dkrails-run`
- `dkrails-compose`

(`dkrails-new` and `dkrails-new-plus` use `DKRAILS_RUBY_VERSION_AT_NEW` instead, since the project being generated does not yet have a `.ruby-version`.)

### Behavior When `.ruby-version` Is Present or Absent

- **When `.ruby-version` exists:**
  DkRails extracts a Ruby version from the first line of the file and uses the corresponding container image.

- **When `.ruby-version` does not exist:**
  DkRails defaults to `latest` as the Ruby-version part of the image tag.

### Accepted `.ruby-version` Format

DkRails looks for a `MAJOR.MINOR.PATCH` pattern
on the **first line** of `.ruby-version`
and uses the first match found.

Accepted examples:

- `3.2.2`
- `ruby-4.0.1` (the numeric `4.0.1` part is extracted)

If no `MAJOR.MINOR.PATCH` sequence is found on the first line,
the command exits with an error.
This design choice ensures unambiguous and reproducible container image selection.

### Relationship to Container Images

The value read from `.ruby-version` is used as the Ruby-version part of the container image tag. DkRails then appends `DKRAILS_RUBY_VERSION_SUFFIX`, if set:

> `ruby:<major.minor.patch><DKRAILS_RUBY_VERSION_SUFFIX>`

For example, with the default empty suffix:

> `.ruby-version`: `3.2.2` -> `ruby:3.2.2`

With `DKRAILS_RUBY_VERSION_SUFFIX="-bookworm"`:

> `.ruby-version`: `3.2.2` -> `ruby:3.2.2-bookworm`

DkRails does not perform version normalization or compatibility checks.

### Changing Ruby Versions

Changing the Ruby version in `.ruby-version` effectively switches the container image used by DkRails.

Shared `GEM_HOME` volumes are keyed by Ruby version, so installed gems are usually separated automatically when the Ruby version changes. If the image or platform ABI also changes, see [Automatic Gem Sharing](#automatic-gem-sharing).

Project-local state under `.dkrails/var/` is still safe to remove if caches, configs, or state files cause issues after a version change.

> **Tip:** You can also override the resolved version explicitly by setting
> `DKRAILS_RUBY_VERSION` in a configuration file or as an environment variable;
> see [Configuration Environment Variables](#configuration-environment-variables).


## Limitations

DkRails is designed as a lightweight, predictable wrapper around Docker.
To maintain simplicity and transparency, it makes several assumptions and trade-offs.

### Not a Security Sandbox

DkRails uses containers to isolate development dependencies, but it is **not** a security sandbox for untrusted code. It is not designed for containment of malicious attacks. Do not use DkRails to evaluate untrusted repositories; use a disposable VM instead.

### Docker User Namespace Remapping

When Docker user namespace remapping is enabled, DkRails disables it for one-shot Docker containers, the Compose `rails-app` service, and the helper container used to initialize volume permissions. Other Compose services, including database and Selenium services, retain the Docker daemon's user namespace configuration.

This is intentional: DkRails prioritizes keeping files generated in your project directory owned by your host user. There is currently no per-project setting to opt out of this behavior; if disabling remapping for these containers is not acceptable in your environment, use Docker rootless mode or [PmRails](https://github.com/wakairo/pmrails) based on Podman, which is rootless by default.

### Container User Identity

To preserve host-side file ownership, DkRails runs Rails containers as container root in Docker rootless mode, and as the host's numeric UID and primary GID otherwise. In non-rootless modes, the image may not define a username for that UID, often producing an `I have no name!` prompt. If the UID cannot be resolved to a user, OpenSSH exits with an error, which can prevent Bundler from fetching Git dependencies over SSH.

If needed, use a custom image that defines a user with the host UID; DkRails' runtime user selection still overrides the Dockerfile's `USER` instruction. To avoid this issue, prefer Docker rootless mode. [PmRails](https://github.com/wakairo/pmrails) is another option, using rootless Podman with `--userns=keep-id` for a closer host-user mapping.

### Host Services from Containers

Unlike PmRails on Podman, DkRails does not add `host.docker.internal` by default. Docker Desktop may provide this hostname automatically, but its availability differs across Docker environments.

On Linux Docker Engine, a `host-gateway` mapping simply gives the already-reachable host gateway a stable, well-known hostname. It does not alter routing or firewall rules, nor is it a security boundary.

However, providing this predictable name can facilitate accidental access and reduce the discovery effort for compromised or malicious code inside a container. Therefore, DkRails leaves this mapping strictly opt-in. This acts as a limited defense-in-depth measure and discourages silently introducing dependencies on host services.

For companion services such as PostgreSQL, MySQL, and Selenium, Mode 3 with Docker Compose is the recommended and reproducible approach. When a service must run on the host, add the following to `.dkrails/compose.yaml`:

```yaml
services:
  rails-app:
    extra_hosts:
    - "host.docker.internal=host-gateway"
```

The host service must listen on an address reachable from Docker’s bridge network, and the host firewall must permit the connection. In particular, a service bound only to `127.0.0.1` may not be reachable on native Linux Docker Engine.

### Remote Docker Daemons Are Not Supported

DkRails passes the project directory and other local paths to Docker as bind-mount sources. Docker resolves these paths on the daemon host rather than on the machine running the Docker CLI. Therefore, remote Docker contexts and remote `DOCKER_HOST` endpoints (e.g., via SSH or TCP) are not supported.

### SELinux Considerations

On systems with SELinux enabled, mounted host directories may not be writable from inside the container.

- DkRails does **not** automatically apply `:z` or `:Z` options to your Rails project directory mount.
- DkRails may apply SELinux relabeling to its own helper mounts, such as the read-only DkRails entrypoint and library mounts.
- If access is denied for project files, adjust SELinux contexts manually with `chcon`, or make the change persistent with `semanage` and `restorecon`.
- This behavior is intentional to avoid implicitly weakening SELinux security policies.


## Contributing

See the [contributing guide](CONTRIBUTING.md).
