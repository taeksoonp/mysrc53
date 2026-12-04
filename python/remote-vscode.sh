#!/bin/bash
#이런 식으로

if [ "$1" = "." ] || [ -z "$1" ]; then
    Where=$PWD
else
    Where=$PWD/$1
fi
eee code.cmd --remote ssh-remote+gg8 $Where
