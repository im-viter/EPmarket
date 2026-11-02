
#!/bin/bash

# Get current price in IRR
get_asset_price() {
    local symbol="$1"
    local crypto dollar

    crypto=$(api_get "/api/crypto/$symbol") || return 1
    dollar=$(api_get "/api/dollar") || return 1

    PRICE_USD=$(echo "$crypto" | jq -r '.price_usd')
    PRICE_RATE=$(echo "$dollar" | jq -r '.rate')
    ASSET_NAME=$(echo "$crypto" | jq -r '.name')

    if [[ ! "$PRICE_USD" =~ ^[0-9]+([.][0-9]+)?$ ]] ||
       [[ ! "$PRICE_RATE" =~ ^[0-9]+([.][0-9]+)?$ ]]; then
        echo "Invalid price data."
        return 1
    fi

    PRICE_IRR=$(awk -v p="$PRICE_USD" -v r="$PRICE_RATE" \
        'BEGIN { printf "%.2f", p * r }')
}


# Show wallet
show_wallet() {
    local cash

    cash=$(awk -F: '$1=="CASH_IRR" {print $2}' "$WALLET_FILE")

    echo "========== WALLET =========="
    echo "Cash: $cash IRR"
    echo

    while IFS=: read -r symbol amount avg_price; do
        [[ "$symbol" == "CASH_IRR" || -z "$symbol" ]] && continue

        if ! get_asset_price "$symbol"; then
            echo "$symbol: Could not get current price."
            continue
        fi

        local current_value profit_loss

        current_value=$(awk -v a="$amount" -v p="$PRICE_IRR" \
            'BEGIN { printf "%.2f", a * p }')

        profit_loss=$(awk -v a="$amount" -v p="$PRICE_IRR" -v avg="$avg_price" \
            'BEGIN { printf "%.2f", a * (p - avg) }')

        echo "Symbol: $symbol"
        echo "Amount: $amount"
        echo "Average Buy Price: $avg_price IRR"
        echo "Current Price: $PRICE_IRR IRR"
        echo "Current Value: $current_value IRR"
        echo "Profit/Loss: $profit_loss IRR"
        echo "----------------------------"

    done < "$WALLET_FILE"
}


# Buy asset
buy_asset() {
    local symbol amount cash old_amount old_avg
    local new_amount new_avg new_cash found=0

    symbol=$(echo "$1" | tr '[:lower:]' '[:upper:]')
    amount="$2"

    if [[ ! "$symbol" =~ ^[A-Z0-9]+$ ]] ||
       [[ ! "$amount" =~ ^[0-9]+([.][0-9]+)?$ ]] ||
       ! awk -v n="$amount" 'BEGIN {exit !(n>0)}'; then
        echo "Invalid symbol or amount."
        return 1
    fi

    cash=$(awk -F: '$1=="CASH_IRR" {print $2}' "$WALLET_FILE")

    if ! awk -v a="$amount" -v c="$cash" 'BEGIN {exit !(a<=c)}'; then
        echo "Insufficient funds."
        return 1
    fi

    get_asset_price "$symbol" || return 1

    old_amount=$(awk -F: -v s="$symbol" '$1==s {print $2}' "$WALLET_FILE")
    old_avg=$(awk -F: -v s="$symbol" '$1==s {print $3}' "$WALLET_FILE")

    old_amount=${old_amount:-0}
    old_avg=${old_avg:-0}

    new_amount=$(awk -v old="$old_amount" -v p="$PRICE_IRR" -v money="$amount" \
        'BEGIN { printf "%.8f", old + money/p }')

    new_avg=$(awk -v old="$old_amount" -v avg="$old_avg" \
        -v money="$amount" -v price="$PRICE_IRR" \
        'BEGIN {
            total = old + money/price
            printf "%.2f", (old*avg + money)/total
        }')

    new_cash=$(awk -v c="$cash" -v a="$amount" \
        'BEGIN { printf "%.2f", c-a }')

    local tmp="$WALLET_FILE.tmp"

    while IFS=: read -r key value avg; do
        if [[ "$key" == "CASH_IRR" ]]; then
            echo "CASH_IRR:$new_cash"
        elif [[ "$key" == "$symbol" ]]; then
            echo "$symbol:$new_amount:$new_avg"
            found=1
        else
            echo "$key:$value${avg:+:$avg}"
        fi
    done < "$WALLET_FILE" > "$tmp"

    if (( found == 0 )); then
        echo "$symbol:$new_amount:$new_avg" >> "$tmp"
    fi

    mv "$tmp" "$WALLET_FILE"

    echo "Purchase successful!"
    echo "Symbol: $symbol"
    echo "Amount spent: $amount IRR"
    echo "Quantity received: $new_amount"
    echo "Unit price: $PRICE_IRR IRR"

    echo "[$(date '+%F %T')] BUY $symbol | $new_amount | $PRICE_USD | $PRICE_IRR | $amount | N/A" \
        >> "$TRADES_LOG"
}


# Sell all holdings
sell_asset() {
    local symbol amount avg_price cash total profit new_cash
    local tmp="$WALLET_FILE.tmp"
    local found=0

    symbol=$(echo "$1" | tr '[:lower:]' '[:upper:]')

    if [[ ! "$symbol" =~ ^[A-Z0-9]+$ ]]; then
        echo "Invalid symbol."
        return 1
    fi

    amount=$(awk -F: -v s="$symbol" '$1==s {print $2}' "$WALLET_FILE")
    avg_price=$(awk -F: -v s="$symbol" '$1==s {print $3}' "$WALLET_FILE")

    if [[ -z "$amount" ]]; then
        echo "You do not own $symbol."
        return 1
    fi

    get_asset_price "$symbol" || return 1

    cash=$(awk -F: '$1=="CASH_IRR" {print $2}' "$WALLET_FILE")

    total=$(awk -v a="$amount" -v p="$PRICE_IRR" \
        'BEGIN { printf "%.2f", a*p }')

    profit=$(awk -v a="$amount" -v p="$PRICE_IRR" -v avg="$avg_price" \
        'BEGIN { printf "%.2f", a*(p-avg) }')

    new_cash=$(awk -v c="$cash" -v t="$total" \
        'BEGIN { printf "%.2f", c+t }')

    while IFS=: read -r key value avg; do
        if [[ "$key" == "CASH_IRR" ]]; then
            echo "CASH_IRR:$new_cash"
        elif [[ "$key" != "$symbol" ]]; then
            echo "$key:$value${avg:+:$avg}"
        else
            found=1
        fi
    done < "$WALLET_FILE" > "$tmp"

    mv "$tmp" "$WALLET_FILE"

    echo "Sale successful!"
    echo "Symbol: $symbol"
    echo "Quantity sold: $amount"
    echo "Total received: $total IRR"
    echo "Profit/Loss: $profit IRR"

    echo "[$(date '+%F %T')] SELL $symbol | $amount | $PRICE_USD | $PRICE_IRR | $total | $profit" \
        >> "$TRADES_LOG"
}

