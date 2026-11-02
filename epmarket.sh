
#!/bin/bash

# ==========================================
# EPMARKET - Main Script
# ==========================================

# Main paths
BASE_DIR="/opt/data/epmarket"
DB_DIR="$BASE_DIR/db"
LOG_DIR="$BASE_DIR/logs"
LIB_DIR="$BASE_DIR/lib"

# Database files
SYMBOLS_FILE="$DB_DIR/symbols.txt"
WALLET_FILE="$DB_DIR/wallet.txt"
ORDERS_FILE="$DB_DIR/orders.txt"

# Log files
TRADES_LOG="$LOG_DIR/trades.log"
MISSED_LOG="$LOG_DIR/missed_trades.log"
ERROR_LOG="$LOG_DIR/error.log"

# API configuration
API_URL="https://epmarket.partcollege.ir"

# Load library files
source "$LIB_DIR/api.sh"
source "$LIB_DIR/market.sh"
source "$LIB_DIR/wallet.sh"
source "$LIB_DIR/orders.sh"
source "$LIB_DIR/statement.sh"


# ==========================================
# Help
# ==========================================

show_help() {
    echo "========================================"
    echo "              EPMARKET"
    echo "========================================"
    echo
    echo "Usage: epmarket [OPTION]"
    echo
    echo "Market:"
    echo "  -a SYMBOL                 Add symbol"
    echo "  -l                        Show watchlist"
    echo "  -d SYMBOL                 Delete symbol"
    echo "  -n SYMBOL                 Show current price"
    echo "  SYMBOL                    Show current price"
    echo "  -u                        Update market data"
    echo
    echo "Wallet:"
    echo "  --wallet                  Show wallet"
    echo "  --buy SYMBOL AMOUNT       Buy crypto"
    echo "  --sell SYMBOL             Sell all holdings"
    echo
    echo "Orders:"
    echo "  --order SYMBOL MIN MAX AMOUNT"
    echo "                            Create automatic order"
    echo
    echo "Reports:"
    echo "  --statement               Show trading statement"
    echo
    echo "Other:"
    echo "  -h, --help                Show this help"
    echo
}


# ==========================================
# Argument validation
# ==========================================

if [[ $# -eq 0 ]]; then
    show_help
    exit 0
fi


# ==========================================
# Main command handler
# ==========================================

case "$1" in

    -h|--help)
        show_help
        ;;

    -a)
        if [[ -z "$2" ]]; then
            echo "Error: Symbol is required."
            exit 1
        fi
        add_symbol "$2"
        ;;

    -l)
        show_watchlist
        ;;

    -d)
        if [[ -z "$2" ]]; then
            echo "Error: Symbol is required."
            exit 1
        fi
        delete_symbol "$2"
        ;;

    -n)
        if [[ -z "$2" ]]; then
            echo "Error: Symbol is required."
            exit 1
        fi
        show_price "$2"
        ;;

    -u)
        update_market
        ;;

    --wallet)
        show_wallet
        ;;

    --buy)
        if [[ -z "$2" || -z "$3" ]]; then
            echo "Usage: epmarket --buy SYMBOL AMOUNT_IRR"
            exit 1
        fi
        buy_asset "$2" "$3"
        ;;

    --sell)
        if [[ -z "$2" ]]; then
            echo "Usage: epmarket --sell SYMBOL"
            exit 1
        fi
        sell_asset "$2"
        ;;

    --order)
        if [[ -z "$2" || -z "$3" || -z "$4" || -z "$5" ]]; then
            echo "Usage: epmarket --order SYMBOL MIN_USD MAX_USD BUY_IRR"
            exit 1
        fi
        create_order "$2" "$3" "$4" "$5"
        ;;

    --statement)
        show_statement
        ;;

    -*)
        echo "Error: Unknown option: $1"
        show_help
        exit 1
        ;;

    *)
        show_price "$1"
        ;;

esac

