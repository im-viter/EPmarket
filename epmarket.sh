#!/bin/bash

# Main configuration
BASE_DIR="/opt/data/epmarket"
DB_DIR="$BASE_DIR/db"
LOG_DIR="$BASE_DIR/logs"

SYMBOLS_FILE="$DB_DIR/symbols.txt"
WALLET_FILE="$DB_DIR/wallet.txt"
ORDERS_FILE="$DB_DIR/orders.txt"

TRADES_LOG="$LOG_DIR/trades.log"
MISSED_LOG="$LOG_DIR/missed_trades.log"
ERROR_LOG="$LOG_DIR/error.log"

API_URL="https://epmarket.partcollege.ir"

#BASE_DIR="/opt/data/epmarket"
LIB_DIR="$BASE_DIR/lib"

source "$LIB_DIR/api.sh"
source "$LIB_DIR/market.sh"
source "$LIB_DIR/wallet.sh"
source "$LIB_DIR/orders.sh"
source "$LIB_DIR/statement.sh"

# Help
show_help() {
    echo "================================"
    echo "          EPMARKET"
    echo "================================"
    echo "Usage: epmarket [OPTION]"
    echo
    echo "Options:"
    echo "  -h                  Show help"
    echo "  -a SYMBOL           Add symbol to watchlist"
    echo "  -l                  Show watchlist"
    echo "  -d SYMBOL           Delete symbol"
    echo "  -n SYMBOL           Show current price"
    echo "  SYMBOL              Show current price"
    echo "  -u                  Update market data"
    echo "  --wallet            Show wallet"
    echo "  --buy SYMBOL AMOUNT Buy crypto"
    echo "  --sell SYMBOL       Sell all of an asset"
    echo "  --order SYMBOL MIN MAX AMOUNT"
    echo "                      Create automatic order"
    echo "  --statement         Show trading statement"
}

# Main argument handler
case "$1" in
    ""|-h)
        show_help
        ;;

    -a)
        echo "Add symbol: $2"
        ;;

    -l)
        echo "Watchlist"
        ;;

    -d)
        echo "Delete symbol: $2"
        ;;

    -n)
        echo "Price: $2"
        ;;

    -u)
        echo "Updating market data..."
        ;;

    --wallet)
        echo "Wallet"
        ;;

    --buy)
        echo "Buy: $2 | Amount: $3"
        ;;

    --sell)
        echo "Sell: $2"
        ;;

    --order)
        echo "Order: $2 | MIN: $3 | MAX: $4 | AMOUNT: $5"
        ;;

    --statement)
        echo "Trading statement"
        ;;

    *)
        echo "Unknown command: $1"
        show_help
        exit 1
        ;;
esac

