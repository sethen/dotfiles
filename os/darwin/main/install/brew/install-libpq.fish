#!/usr/bin/env fish

function install-libpq
    running-message install-libpq

    # postgres client tools (psql, pg_dump) without the server; the server runs
    # in docker here. keg-only, so config.fish puts its bin on PATH
    brew-install-package libpq
end
