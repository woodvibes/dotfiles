#!/bin/sh
# Follow the agent-chat log, printing each new entry once.
#
# usage: follow.sh LOG STATE
#
# STATE holds the byte offset of the next unread entry, so a restarted follow
# picks up exactly where the last one stopped. An empty STATE starts at the
# current end of LOG, skipping entries written before the first run.

LOG=$1
STATE=$2

# byte lengths, not character lengths, so offsets stay right with UTF-8
export LC_ALL=C

# current byte size of LOG, 0 if it doesn't exist
size() {
	s=$(wc -c 2>/dev/null <"$LOG" | tr -d ' ')
	echo "${s:-0}"
}

if [ ! -s "$STATE" ]; then
	size >"$STATE"
fi

off=$(cat "$STATE")

# log was truncated, replaced, or removed since the last run
if [ "$off" -gt "$(size)" ]; then
	off=0
fi

# -F keeps retrying if LOG doesn't exist yet
tail -c +"$((off + 1))" -F "$LOG" 2>/dev/null | while IFS= read -r line; do
	printf '%s\n' "$line"
	off=$((off + ${#line} + 1))
	# tail starts over from the top when LOG is truncated or replaced, so an
	# offset past the end means this line is the first of the new file
	if [ "$off" -gt "$(size)" ]; then
		off=$((${#line} + 1))
	fi
	echo "$off" >"$STATE"
done
