# Dependências — submenu "deps".
# O node_modules do container é volume anônimo: o --build sozinho reaproveita o antigo, então a
# imagem teria o pacote novo e o container não. Daí o --renew-anon-volumes.
# api, worker e migrate dividem o mesmo package.json.

_add_pkg() {   # dir pkg [-D|--dev] -- depois: serviços do compose a recriar
    local dir="$1" pkg="${2:-}" dev="" ; shift 2 || true
    [[ -n "$pkg" ]] || { warn "uso: ./menu deps $dir <pacote> [-D|--dev]"; return 1; }
    [[ "${1:-}" == "-D" || "${1:-}" == "--dev" ]] && dev="--save-dev"
    docker run --rm "${AS_ME[@]}" -v "$PWD/$dir:/app" -w /app "$NODE_IMAGE" \
        npm install --package-lock-only $dev "$pkg"
}

## Adiciona pacote ao backend: ./menu deps backend <pacote> [--dev]
deps_backend() {
    _add_pkg backend "$@" || return 1
    docker compose --profile dev up -d --build --renew-anon-volumes migrate api worker
}

## Adiciona pacote ao frontend: ./menu deps frontend <pacote> [--dev]
deps_frontend() {
    _add_pkg frontend "$@" || return 1
    docker compose --profile dev up -d --build --renew-anon-volumes frontend
}
