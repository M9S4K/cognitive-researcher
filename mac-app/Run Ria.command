#!/bin/bash
# Double-click in Finder to build Ria and open it.
set -euo pipefail
cd "$(dirname "$0")"
./build-app.sh
open build/Ria.app
