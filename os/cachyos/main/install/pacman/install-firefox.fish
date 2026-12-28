#!/usr/bin/env fish

function install-firefox
    running-message install-firefox

    yay-queue-package firefox
end
