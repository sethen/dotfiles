#!/usr/bin/env fish

function install-docker
    running-message install-docker

    # the engine. mise supplies docker-cli and docker-compose, but neither ships
    # dockerd, and enable-docker-service in run-common-pre needs docker.service to
    # exist. runs in pre for that reason.
    sudo-apt-install-package docker.io
end
