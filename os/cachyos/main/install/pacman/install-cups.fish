#!/usr/bin/env fish

function install-cups
    running-message install-cups

    # printing. modern network printers speak ipp everywhere / airprint, so cups
    # prints to them driverless and no vendor driver is needed. cups-filters converts jobs to the raster formats those
    # printers take, and system-config-printer is the gui for managing queues.
    # avahi and nss-mdns ship with cachyos, and systemd-resolved already answers
    # .local names, so printer discovery needs nothing extra.
    yay-queue-package cups
    yay-queue-package cups-filters
    yay-queue-package system-config-printer
end
