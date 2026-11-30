#!/usr/bin/env bash
set -euo pipefail

app="$HOME/nodeapp"
version=24.22.3
node_dir="$HOME/.local/node-$version"
node="$node_dir/bin/node"
service=node-ci.service
mkdir -p "$HOME/.local"
temp=$(mktemp -d "$HOME/.local/node-ci.XXXXXXXX")
trap 'rm -rf -- "$temp"' EXIT

if [[ ! -x "$node" ]]; then
    release="node-v$version-linux-x64"
    curl --fail --silent --show-error --location --retry 3 \
        "https://nodejs.org/dist/v$version/$release.tar.xz" -o "$temp/node.tar.xz"
    printf '%s  %s\n' 4f2b175a6d53a5c617a80dba2676238a0688cef28c6da4eba35c7d844e66fcfb \
        "$temp/node.tar.xz" | sha256sum --check
    tar -xJf "$temp/node.tar.xz" -C "$temp"
    mv -T "$temp/$release" "$node_dir"
fi

"$node" --check "$app/index.next.js"
cat > "$temp/$service" <<EOF
[Unit]
Description=Node CI app
After=network.target

[Service]
User=$(id -un)
WorkingDirectory=$app
Environment=PORT=3000
ExecStart=$node $app/index.js
Restart=on-failure

[Install]
WantedBy=multi-user.target
EOF

sudo -n install -m 644 "$temp/$service" "/etc/systemd/system/$service"
sudo -n systemctl daemon-reload
sudo -n systemctl enable "$service"

if [[ -f "$app/index.js" ]]; then
    cp "$app/index.js" "$temp/index.js"
fi
mv "$app/index.next.js" "$app/index.js"

if sudo -n systemctl restart "$service" &&
    response=$(curl --fail --silent --show-error --retry 5 --retry-connrefused --retry-delay 1 http://127.0.0.1:3000/) &&
    [[ "$response" == 'Hello world' ]]; then
    printf '%s\n' "$response"
    exit 0
fi

if [[ -f "$temp/index.js" ]]; then
    mv "$temp/index.js" "$app/index.js"
    sudo -n systemctl restart "$service"
else
    sudo -n systemctl disable --now "$service"
    rm -f "$app/index.js"
fi
exit 1
