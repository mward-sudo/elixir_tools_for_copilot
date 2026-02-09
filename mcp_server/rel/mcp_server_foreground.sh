#!/bin/sh
# Elixir MCP Server - Foreground mode for MCP (stdin/stdout communication)

set -e

readlink_f () {
  cd "$(dirname "$1")" > /dev/null
  filename="$(basename "$1")"
  if [ -h "$filename" ]; then
    readlink_f "$(readlink "$filename")"
  else
    echo "$(pwd -P)/$filename"
  fi
}

SELF=$(readlink_f "$0")
RELEASE_ROOT="$(CDPATH='' cd "$(dirname "$SELF")/.." && pwd -P)"

export RELEASE_ROOT
export RELEASE_NAME="${RELEASE_NAME:-mcp_server}"
export RELEASE_VSN="${RELEASE_VSN:-"$(cut -d' ' -f2 "$RELEASE_ROOT/releases/start_erl.data")"}"

exec "$RELEASE_ROOT/erts-16.1/bin/erl" \
  -noshell \
  -boot "$RELEASE_ROOT/releases/$RELEASE_VSN/start" \
  -boot_var RELEASE_LIB "$RELEASE_ROOT/lib" \
  -config "$RELEASE_ROOT/releases/$RELEASE_VSN/sys.config" \
  -args_file "$RELEASE_ROOT/releases/$RELEASE_VSN/vm.args"
