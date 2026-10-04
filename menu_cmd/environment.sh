# Comandos do projeto (menu principal). Toda função com um comentário `## descrição`
# logo acima vira comando do menu; funções sem ele são helpers e o menu ignora.
# (info/warn/error e as variáveis de cor vêm do ./menu.)

# Imagem usada para mexer em package.json/lock e gerar chaves sem node no host.
# Mesma versão dos Dockerfiles, para o lock sair igual ao que o build instala.
NODE_IMAGE="${NODE_IMAGE:-node:26-alpine}"
AS_ME=(--user "$(id -u):$(id -g)" -e npm_config_cache=/tmp/.npm)

# Produção: VPS com nginx de borda e certbot, como os outros apps de lá.
VPS="${VPS:-root@76.13.172.71}"
VPS_PATH="${VPS_PATH:-/root/cripto}"
DOMAIN="${DOMAIN:-cripto.paulonavarro.com}"

_check_keys() {
    if [[ ! -f keys/sealing.dev.pub || ! -f secrets/sealing.dev.key ]]; then
        warn "Chaves de selagem não existem — rode './menu keys'."; return 1
    fi
}

_check_prod() {
    if [[ ! -f .env ]]; then
        warn ".env não existe — rode './menu env' e troque as senhas."; return 1
    fi
    if [[ ! -f keys/sealing.prod.pub || ! -f secrets/sealing.prod.key ]]; then
        warn "Chaves de selagem de prod não existem — rode './menu keys'."; return 1
    fi
}

# O compose interpola as variáveis de todos os perfis, inclusive o prod. O .env de exemplo
# satisfaz todos, por isso o dev cria o .env sozinho.
## Sobe o stack de desenvolvimento (Vite + api + worker com reload)
dev() {
    env
    _check_keys
    info "Subindo em modo dev → http://localhost:${CRIPTO_DEV_PORT:-5175}"
    docker compose --profile dev up --build
}

## Sobe o dev em background
dev_detached() {
    env
    _check_keys
    docker compose --profile dev up -d --build
}

## Sobe o stack de produção (build + nginx)
prod() {
    _check_prod
    info "Subindo em modo prod → http://localhost:${CRIPTO_PORT:-8084}"
    docker compose --profile prod up --build
}

## Sobe o prod em background
prod_detached() {
    _check_prod
    docker compose --profile prod up -d --build
}

## Derruba tudo (dev e prod), mantendo os volumes
down() { docker compose --profile dev --profile prod down; }

## Acompanha os logs do stack em execução
logs() { docker compose --profile dev --profile prod logs -f --tail 50; }

## Mostra o status dos containers
ps() { docker compose --profile dev --profile prod ps -a; }

## Rebuild das imagens de produção sem subir
build() { docker compose --profile prod build; }

## Cria o .env a partir do .env.example (não sobrescreve)
env() {
    if [[ -f .env ]]; then
        warn ".env já existe — nada a fazer."
    else
        cp .env.example .env
        echo -e "${GREEN}.env criado. Em prod, troque todas as senhas.${NC}"
    fi
}

## Gera os pares de chaves de selagem de dev e prod (nunca sobrescreve)
keys() {
    docker run --rm "${AS_ME[@]}" -v "$PWD:/w" -w /w "$NODE_IMAGE" node backend/scripts/keys.ts
    warn "Guarde uma cópia de secrets/sealing.prod.key fora desta máquina."
}

## Aplica migrations novas no banco de dev (a api e o worker seguem de pé)
migrate() { docker compose --profile dev up migrate; }

## Roda todos os scripts/*-smoke.ts contra o dev de pé (para no primeiro que falhar)
smoke() { docker compose --profile tools run --rm --build tools; }

## tsc no backend e no frontend
typecheck() {
    docker compose --profile dev exec api npx tsc --noEmit
    docker compose --profile dev exec frontend npx tsc --noEmit
}

## Força uma coleta agora e mostra o log do worker
collect() {
    docker compose --profile dev exec -T db sh -c 'psql -U "$POSTGRES_USER" "$POSTGRES_DB" -qc "notify collect_now"'
    info "Coleta pedida. Log do worker (Ctrl-C sai):"
    docker compose --profile dev logs -f --since 5s worker
}
