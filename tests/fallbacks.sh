#!/usr/bin/env bash
set -eu

cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# Run a copy against local fixtures, even on hosts with lspci installed.
sed -e 's|/etc/os-release|os-release|g' -e 's|/proc/cpuinfo|cpuinfo|g' simfetch > "$tmp/simfetch"
cd "$tmp"
mkdir bin
for tool in awk basename cat cut echo free grep head hostname sed uname uptime xargs; do
    ln -s "$(type -P "$tool")" "bin/$tool"
done

check_info() {
    PATH="$PWD/bin" "$BASH" simfetch > output 2> errors
    if [[ -s errors ]]; then
        cat errors >&2
        exit 1
    fi
    # The information column starts after the 20-character logo and one space.
    cut -c22- output | grep -E '^(OS|CPU|GPU):' > actual
    printf 'OS: %s\nCPU: %s\nGPU: %s\n' "$1" "$2" "$3" > expected
    diff -u expected actual
}

echo 'PRETTY_NAME=TestLinux' > os-release
echo 'processor : 0' > cpuinfo
check_info TestLinux unknown unknown

echo "PRETTY_NAME='Test Linux'" > os-release
echo 'Hardware : Test board' > cpuinfo
printf '#!/bin/sh\ncat pci\n' > bin/lspci
chmod +x bin/lspci
: > pci
check_info 'Test Linux' 'Test board' unknown

echo 'PRETTY_NAME="Example OS"' > os-release
printf 'model name : Example CPU\nmodel name : Other CPU\n' > cpuinfo
cat > pci <<'PCI'
00:02.0 VGA compatible controller: Integrated GPU
00:01.0 Audio device: Display Audio
0000:01:00.0 3D controller: Discrete GPU
PCI
check_info 'Example OS' 'Example CPU' 'Integrated GPU, Discrete GPU'

: > os-release
: > cpuinfo
echo '00:01.0 Audio device: Display Audio' > pci
check_info unknown unknown unknown
