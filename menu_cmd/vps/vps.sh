# Produção na VPS — submenu "vps" (VPS, VPS_PATH e DOMAIN vêm de environment.sh).

## Shell na VPS, já na pasta do projeto
vps_shell() { ssh -t "$VPS" "cd $VPS_PATH && exec bash -l"; }

## Acompanha os logs de produção na VPS
vps_logs() { ssh "$VPS" "cd $VPS_PATH && docker compose --profile prod logs -f --tail 50"; }

## Status dos containers de produção na VPS
vps_ps() { ssh "$VPS" "cd $VPS_PATH && docker compose --profile prod ps"; }

## Reinicia o stack de produção na VPS (sem rebuild)
vps_restart() { ssh "$VPS" "cd $VPS_PATH && docker compose --profile prod restart"; }

## Força uma coleta na produção
vps_collect() {
    ssh "$VPS" "cd $VPS_PATH && docker compose --profile prod exec -T db-prod sh -c 'psql -U \"\$POSTGRES_USER\" \"\$POSTGRES_DB\" -qc \"notify collect_now\"'"
}

## Emite o certificado do domínio na VPS (primeira instalação)
vps_cert() {
    ssh "$VPS" "mkdir -p /var/www/certbot && certbot --nginx -d $DOMAIN --non-interactive --agree-tos --register-unsafely-without-email --keep-until-expiring"
}

## Validade do certificado e teste de renovação
vps_cert_status() {
    ssh "$VPS" "certbot certificates --cert-name $DOMAIN && certbot renew --cert-name $DOMAIN --dry-run"
}

## Manda a chave privada de selagem de produção para a VPS (uma vez)
vps_key() {
    if [[ ! -f secrets/sealing.prod.key ]]; then
        warn "secrets/sealing.prod.key não existe — rode './menu keys'."; return 1
    fi
    scp secrets/sealing.prod.key "$VPS:$VPS_PATH/secrets/sealing.prod.key"
    ssh "$VPS" "chmod 600 $VPS_PATH/secrets/sealing.prod.key && chown 1000:1000 $VPS_PATH/secrets/sealing.prod.key"
    echo -e "${GREEN}Chave no lugar. Guarde uma cópia fora daqui e da VPS.${NC}"
}
