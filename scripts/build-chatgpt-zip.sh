#!/bin/sh
# Build dist/schedulenchill-chatgpt-plugin.zip from packages/chatgpt.
# The package contents sit at the ZIP root, as the OpenAI plugin portal expects.
set -eu
cd "$(dirname "$0")/.."
mkdir -p dist
rm -f dist/schedulenchill-chatgpt-plugin.zip
(cd packages/chatgpt && zip -r -X -q ../../dist/schedulenchill-chatgpt-plugin.zip . -x '.*' '*/.*')
echo "dist/schedulenchill-chatgpt-plugin.zip"
