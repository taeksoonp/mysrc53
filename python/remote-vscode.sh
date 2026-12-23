#!/bin/bash

if [ $# -eq 0 ] || [ "$1" = "--help" ]; then
  echo "사용법: code <path>"
  exit 1
fi

eee code.cmd --remote ssh-remote+gg8 `realpath $1`
