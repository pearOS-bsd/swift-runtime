#!/bin/sh
# SPDX-License-Identifier: BSD-2-Clause
# macOS: runs tests/xpc.swift as a launchd job and its client, with Apple's libswiftXPC or ours at either end.
#   sh tests/xpc.sh LIBDIR     prints one line per combination; "apple apple" is the reference
L=$(cd "$1" && pwd); T=$(cd "$(dirname "$0")" && pwd); D=/tmp/swxpc; L1=org.pearos.test.swiftxpc; U=gui/$(id -u); launchctl print $U >/dev/null 2>&1 || U=user/$(id -u)
mkdir -p $D && xcrun swiftc -suppress-warnings "$T/xpc.swift" -o $D/xpc || exit 1
for server in apple ours; do
	env=; [ $server = ours ] && env="<key>EnvironmentVariables</key><dict><key>DYLD_LIBRARY_PATH</key><string>$L</string></dict>"
	printf '<?xml version="1.0" encoding="UTF-8"?>\n<plist version="1.0"><dict><key>Label</key><string>%s</string><key>ProgramArguments</key><array><string>%s</string><string>serve</string></array><key>MachServices</key><dict><key>%s</key><true/></dict>%s</dict></plist>\n' $L1 $D/xpc $L1 "$env" > $D/job.plist
	launchctl bootout $U/$L1 2>/dev/null; sleep 1
	launchctl bootstrap $U $D/job.plist || exit 1
	for client in apple ours; do
		p=; [ $client = ours ] && p=$L
		DYLD_LIBRARY_PATH=$p $D/xpc > $D/$client-$server.txt 2>&1; rc=$?
		[ $client$server = appleapple ] && cp $D/$client-$server.txt $D/reference.txt
		if cmp -s $D/reference.txt $D/$client-$server.txt; then r=SAME; else r=DIFFERENT; fi
		echo "client=$client server=$server rc=$rc lines=$(wc -l < $D/$client-$server.txt | tr -d ' ') $r"
	done
	launchctl bootout $U/$L1
done
