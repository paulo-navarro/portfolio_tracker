# Ferramentas, demo e testes de navegador — submenu "tools".
# Os testes de navegador rodam num Chrome headless num container, na rede do compose.

PUPPETEER_IMAGE="${PUPPETEER_IMAGE:-zenika/alpine-chrome:with-puppeteer}"

# Pede a chave sem eco e passa por variável de ambiente: não fica no histórico do shell
# nem na linha de comando de processo nenhum.
## Cadastra uma conta de corretora no dev: ./menu tools seal-account binance|okx [label]
tools_seal_account() {
    local kind="${1:-}" label="${2:-${1:-}}" APIKEY SECRET PASSPHRASE
    if [[ "$kind" != binance && "$kind" != okx ]]; then
        warn "uso: ./menu tools seal-account binance|okx [label]"; return 1
    fi
    read -r -p "API key: " APIKEY
    read -r -s -p "Secret: " SECRET; echo
    if [[ "$kind" == okx ]]; then read -r -s -p "Passphrase: " PASSPHRASE; echo; fi
    export APIKEY SECRET PASSPHRASE
    docker compose --profile tools run --rm -e APIKEY -e SECRET -e PASSPHRASE \
        -e KIND="$kind" -e LABEL="$label" tools npx tsx scripts/seal-account.ts
}

## Coloca a planilha como portfólio de demonstração no dev (com 90 dias de histórico real)
tools_demo() { docker compose --profile tools run --rm tools npx tsx scripts/demo.ts; }

## Apaga o portfólio de demonstração
tools_demo_clear() { docker compose --profile tools run --rm tools npx tsx scripts/demo.ts --clear; }

## Consulta de verdade Binance, OKX e cryptoprices.cc (TICKERS="BTC ETH")
tools_market_live() {
    docker compose --profile tools run --rm -e TICKERS="${TICKERS:-BTC ETH HBAR LDO USDT}" tools npx tsx scripts/market-live.ts
}

## Contas pela tela, de ponta a ponta, num Chrome headless (precisa do dev de pé)
tools_e2e() {
    local status=0
    docker run --rm --network cripto_default -v "$PWD/e2e:/usr/src/app/e2e:ro" \
        -v "$PWD/e2e/out:/out" "$PUPPETEER_IMAGE" node e2e/accounts.js || status=$?
    docker compose --profile dev exec -T db sh -c 'psql -U "$POSTGRES_USER" "$POSTGRES_DB" -q' < e2e/cleanup.sql
    return "$status"
}

## Instalação, cache e offline, contra o build de produção (BASE=http://cripto-prodtest)
tools_pwa_check() {
    docker run --rm --network cripto_default -e BASE="${BASE:-http://cripto-prodtest}" \
        -v "$PWD/e2e:/usr/src/app/e2e:ro" "$PUPPETEER_IMAGE" node e2e/pwa.js
}

## Capturas de todas as telas em e2e/out/ (SCHEME=light|dark; precisa do demo)
tools_shots() {
    docker run --rm --network cripto_default -e SCHEME="${SCHEME:-dark}" -v "$PWD/e2e:/usr/src/app/e2e:ro" \
        -v "$PWD/e2e/out:/out" "$PUPPETEER_IMAGE" node e2e/shots.js
}
