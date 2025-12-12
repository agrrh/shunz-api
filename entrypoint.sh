#!/bin/bash

echo "# Starting program ..."

socat TCP-LISTEN:8080,reuseaddr,fork EXEC:./shunz.sh
