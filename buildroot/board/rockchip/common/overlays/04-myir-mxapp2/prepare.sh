#!/bin/bash -e

[ ! "$(echo $1 | grep recovery)" ] && [ ! "$(echo $1 | grep core)" ]
