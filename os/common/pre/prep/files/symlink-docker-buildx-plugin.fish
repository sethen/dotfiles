#!/usr/bin/env fish

function symlink-docker-buildx-plugin
    running-message symlink-docker-buildx-plugin

    # same reason as symlink-docker-compose-plugin: `docker buildx` is a cli
    # plugin and the docker cli never looks on PATH for one. Without buildx the
    # cli falls back to the classic builder, which cannot do BuildKit features
    # such as `--secret`, so any compose build that mounts a secret fails. aqua
    # ships the binary under its plugin name rather than as `docker-buildx`.
    set -l MISE_DATA (set -q MISE_DATA_DIR; and echo $MISE_DATA_DIR; or echo $HOME/.local/share/mise)
    set -l BUILDX_BINARY $MISE_DATA/installs/aqua-docker-buildx/latest/docker-cli-plugin-docker-buildx
    set -l PLUGINS_DIRECTORY $HOME/.docker/cli-plugins

    create-directory-if-not-exists $PLUGINS_DIRECTORY

    make-symlink $BUILDX_BINARY $PLUGINS_DIRECTORY/docker-buildx
end
