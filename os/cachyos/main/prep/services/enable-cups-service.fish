#!/usr/bin/env fish

function enable-cups-service
    running-message enable-cups-service

    if not systemctl list-unit-files cups.service >/dev/null 2>&1
        error-message "no cups.service found, install cups first"

        return 1
    end

    # enable and start are separate states: a machine can have one without the
    # other, and both matter. --now covers the start half of enable.
    if test (systemctl is-enabled cups 2>/dev/null) != enabled
        information-message "enabling cups service"

        sudo systemctl enable --now cups
    else if test (systemctl is-active cups 2>/dev/null) != active
        information-message "starting cups service"

        sudo systemctl start cups
    else
        success-message "cups service already enabled and running"
    end
end
