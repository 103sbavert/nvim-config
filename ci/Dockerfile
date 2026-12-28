FROM cgr.dev/chainguard/wolfi-base:latest

ARG NVIM_VERSION=v0.11.4
ARG TS_VERSION=v0.25.10

RUN apk add --no-cache git make build-base curl ca-certificates \
 && curl -fsSL "https://github.com/neovim/neovim/releases/download/${NVIM_VERSION}/nvim-linux-x86_64.tar.gz" \
      | tar -C /opt -xz \
 && ln -s /opt/nvim-linux-x86_64/bin/nvim /usr/local/bin/nvim \
 && curl -fsSL "https://github.com/tree-sitter/tree-sitter/releases/download/${TS_VERSION}/tree-sitter-linux-x64.gz" \
      | gunzip > /usr/local/bin/tree-sitter \
 && chmod 0755 /usr/local/bin/tree-sitter \
 && apk del curl \
 && git config --system --add safe.directory '*'

ENTRYPOINT []
