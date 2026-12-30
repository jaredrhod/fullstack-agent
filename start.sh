#!/bin/bash
# fullstack-agent: give your AI a full stack — memory, voice, face, hands.
# Copyright (C) 2026 Jared Rhodenizer
#
# This program is free software: you can redistribute it and/or modify
# it under the terms of the GNU Affero General Public License as published
# by the Free Software Foundation, either version 3 of the License, or
# (at your option) any later version.
#
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
# GNU Affero General Public License for more details.
#
# You should have received a copy of the GNU Affero General Public License
# along with this program. If not, see <https://www.gnu.org/licenses/>.
#
# SPDX-License-Identifier: AGPL-3.0-or-later

# Starts the agent's pieces, in the right order:
#   ai-visualizer (the face, opens in your browser)
#   barehands     (the hands, URL printed; open it when you want the board)
#   backtalk      (the voice, runs in this terminal; Ctrl-C stops EVERYTHING)
# Pieces you didn't install are skipped automatically.
#
#   ./start.sh          everything installed
#   ./start.sh voice    the voice and the face (no hands)
#   ./start.sh hands    the voice and the hands board (no face)

HERE="$(cd "$(dirname "$0")" && pwd)"
HOME_DIR="$(dirname "$HERE")"
# No argument means everything. An argument this does not know is an error:
# it used to fall through and start every piece, the camera board included.
# Capitals are accepted.
MODE="$(printf '%s' "${1-all}" | tr '[:upper:]' '[:lower:]')"
case "$MODE" in
  all|voice|hands) ;;
  *)
    echo "start.sh does not know the mode '${1-}'."
    echo "Use:  ./start.sh   (everything),  ./start.sh voice,  or  ./start.sh hands"
    exit 2
    ;;
esac
PIDS=()
NAMES=()

cleanup() {
  trap - EXIT INT TERM
  for p in "${PIDS[@]}"; do kill "$p" 2>/dev/null; done
  echo
  echo "agent stopped."
}
trap cleanup EXIT INT TERM

# A server that dies in its first second used to say nothing: its "starting"
# line had already printed, and its own error scrolled away under the voice.
# Exit code 0 is deliberately quiet: that is the face finding one already
# running and stepping aside, which is the face working.
report_early_exits() {
  [ ${#PIDS[@]} -eq 0 ] && return
  sleep 1
  local i
  for i in "${!PIDS[@]}"; do
    if ! kill -0 "${PIDS[$i]}" 2>/dev/null; then
      wait "${PIDS[$i]}" 2>/dev/null
      if [ $? -ne 0 ]; then
        echo "  warning: the ${NAMES[$i]} stopped right after starting. Its own error is just above."
        echo "           The usual cause is its port already being in use. If one is still"
        echo "           running from an earlier window, that one is still serving."
      fi
    fi
  done
}

echo "fullstack-agent: starting from $HOME_DIR"

if [ -d "$HOME_DIR/ai-visualizer" ] && [ "$MODE" != "hands" ]; then
  (cd "$HOME_DIR/ai-visualizer" && exec python3 server.py) &
  PIDS+=($!)
  NAMES+=("face")
  echo "  face:  starting (your browser opens on the visualizer)"
fi

if [ -d "$HOME_DIR/barehands" ] && [ "$MODE" != "voice" ]; then
  (cd "$HOME_DIR/barehands" && exec python3 server.py) &
  PIDS+=($!)
  NAMES+=("hands")
  echo "  hands: starting (open the printed URL in Chrome when you want the board)"
fi

report_early_exits

if [ -d "$HOME_DIR/backtalk" ]; then
  echo "  voice: starting (hold your talk key and speak; Ctrl-C here stops everything)"
  cd "$HOME_DIR/backtalk" && ./run.sh
else
  echo
  if [ ${#PIDS[@]} -eq 0 ]; then
    echo "Nothing to start: none of the pieces this would open are installed here."
    trap - EXIT INT TERM
    exit 0
  fi
  echo "No voice installed; servers are up. Ctrl-C stops everything."
  wait
fi
