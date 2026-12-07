#!/usr/bin/env fish

function install-mysql-client
    running-message install-mysql-client

    # the macOS counterpart of mariadb-clients on linux. keg-only, so
    # config.fish puts its bin on PATH
    brew-install-package mysql-client
end
