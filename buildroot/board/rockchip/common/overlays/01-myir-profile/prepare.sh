#!/bin/bash -e

[ -f $TARGET_DIR/etc/passwd ] && sed -i 's/root:[^:]*:/root::/g' $TARGET_DIR/etc/passwd
[ -f $TARGET_DIR/etc/shadow ] && sed -i 's/root:[^:]*:/root::/g' $TARGET_DIR/etc/shadow
[ ! "$(echo $1 | grep recovery )" ]
