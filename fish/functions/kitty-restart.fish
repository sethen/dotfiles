#!/usr/bin/env fish

function kitty-restart
    running-message kitty-restart

    # kitty only draws herdr now, and herdr's server is not kitty's child (see
    # herdr-start), so this closes the windows and nothing else: the agents,
    # servers and logs keep running, and the next kitty window reattaches.
    pkill -x kitty

    information-message "herdr is still running; open a terminal to reattach"
end
