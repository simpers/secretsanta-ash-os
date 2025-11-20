#!/usr/bin/env sh

set -e

cd -P -- "$(dirname -- "$0")/assets/vendor"

echo "Updating daisyUI"
curl -sLO https://github.com/saadeghi/daisyui/releases/latest/download/daisyui.js

echo "Updating daisyUI theme plugin"
curl -sLO https://github.com/saadeghi/daisyui/releases/latest/download/daisyui-theme.js
