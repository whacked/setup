#!/usr/bin/env bash

get-keepass-password() {
    _entry="$1"
    PATH=$PATH:/Applications/KeePassXC.app/Contents/MacOS
    keepassxc-cli show -sa password /Volumes/VERACRYPT1/enc/Database.kbdx "${_entry}"
}
