#!/usr/bin/env bash
# Source from the MacExt checkout. The installed source launcher also works
# when the drive is absent, before this checkout can be accessed.
PLENARA_STORAGE_ENVIRONMENT=$("$HOME/Documents/code/plenara.sh" --environment) || return 1
eval "$PLENARA_STORAGE_ENVIRONMENT"
python3 -B tool/check-storage-links.py
if [ "$?" != 0 ]; then return 1; fi
