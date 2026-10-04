# Banco — submenu "db". O usuário e o banco saem do ambiente do próprio container.

TUNNEL_PORT="${TUNNEL_PORT:-15434}"

## psql no banco de desenvolvimento (como dono)
db_shell() {
    docker compose --profile dev exec db sh -c 'psql -U "$POSTGRES_USER" "$POSTGRES_DB"'
}

## Dump do banco de dev para backups/
db_backup() {
    mkdir -p backups
    local f="backups/cripto-dev-$(date +%Y%m%d-%H%M).sql.gz"
    docker compose --profile dev exec -T db sh -c 'pg_dump -U "$POSTGRES_USER" "$POSTGRES_DB"' | gzip > "$f"
    echo -e "${GREEN}$f  ($(du -h "$f" | cut -f1))${NC}"
}

## psql no banco de produção, na VPS
db_prod_shell() {
    ssh -t "$VPS" "cd $VPS_PATH && docker compose --profile prod exec db-prod sh -c 'psql -U \"\$POSTGRES_USER\" \"\$POSTGRES_DB\"'"
}

## Traz um dump da produção para backups/ (rode antes de mexer no banco)
db_prod_backup() {
    mkdir -p backups
    local f="backups/cripto-prod-$(date +%Y%m%d-%H%M).sql.gz"
    ssh "$VPS" "cd $VPS_PATH && docker compose --profile prod exec -T db-prod sh -c 'pg_dump -U \"\$POSTGRES_USER\" \"\$POSTGRES_DB\"'" | gzip > "$f"
    if [[ ! -s "$f" ]]; then
        warn "dump veio vazio — nada foi salvo"; rm -f -- "$f"; return 1
    fi
    echo -e "${GREEN}$f  ($(du -h "$f" | cut -f1))${NC}"
}

# O db-prod não publica porta nem na VPS: o cliente gráfico entra por um túnel ssh.
# O IP do container muda a cada deploy, então é perguntado na hora.
## Túnel ssh até o banco de produção em 127.0.0.1:$TUNNEL_PORT (Ctrl-C fecha)
db_prod_tunnel() {
    local ip
    ip=$(ssh "$VPS" "docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' cripto-db-prod")
    [[ -n "$ip" ]] || { warn "cripto-db-prod não está no ar na VPS — veja './menu vps ps'."; return 1; }
    info "127.0.0.1:$TUNNEL_PORT → $ip:5432 (usuário e senha do .env da VPS)"
    ssh -N -L "$TUNNEL_PORT:$ip:5432" "$VPS"
}
