#!/usr/bin/env fish

function sudo-apt-install-package
    running-message sudo-apt-install-package

    set PACKAGE $argv[1]

    # asked by exact name: a search also finds longer names, nginx in nginx-common.
    # the status matters too, a removed package stays listed while its config does
    if not dpkg-query -W -f '${Status}' $PACKAGE 2>/dev/null | grep -q 'ok installed'
        information-message "installing $PACKAGE"

        sudo apt-get install $PACKAGE -y
    else
        success-message "$PACKAGE already installed"
    end
end
