#!/usr/bin/env fish

function install-firefox
    running-message install-firefox

    # ubuntu's apt package only installs this snap
    sudo-snap-install-package firefox
    set-default-browser firefox_firefox.desktop
end
