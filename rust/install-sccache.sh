#!/bin/bash
# Instala o sccache fixado, conferindo o sha256 do release oficial. Idempotente.
set -euo pipefail
v=0.19.0
dst=~/.local/bin/sccache
if [ -x "$dst" ] && [ "$("$dst" --version)" = "sccache $v" ]; then echo "ok: sccache $v já instalado"; exit 0; fi
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT; cd "$t"
f=sccache-v$v-x86_64-unknown-linux-musl
curl -sfLO https://github.com/mozilla/sccache/releases/download/v$v/$f.tar.gz
curl -sfLO https://github.com/mozilla/sccache/releases/download/v$v/$f.tar.gz.sha256
echo "$(cut -d' ' -f1 $f.tar.gz.sha256)  $f.tar.gz" | sha256sum -c -
tar xzf $f.tar.gz; install -D -m 755 $f/sccache "$dst"; "$dst" --version
