
#!/bin/bash

# Show current price
show_price() {
    local symbol
    local crypto dollar
    local name price_usd change trend rate price_irr

    symbol=$(echo "$1" | tr '[:lower:]' '[:upper:]')

    if [[ ! "$symbol" =~ ^[A-Z0-9]+$ ]]; then
        echo "Invalid symbol."
        return 1
    fi

    crypto=$(api_get "/api/crypto/$symbol") || return 1
    dollar=$(api_get "/api/dollar") || return 1

    name=$(echo "$crypto" | jq -r '.name')
    price_usd=$(echo "$crypto" | jq -r '.price_usd')
    change=$(echo "$crypto" | jq -r '.change_24h')
    trend=$(echo "$crypto" | jq -r '.trend')
    rate=$(echo "$dollar" | jq -r '.rate')

    if [[ "$price_usd" == "null" || "$rate" == "null" ]]; then
        echo "Invalid API response."
        return 1
    fi

    price_irr=$(awk -v p="$price_usd" -v r="$rate" \
        'BEGIN { printf "%.2f", p * r }')

    echo "------------------------------"
    echo "Symbol: $symbol"
    echo "Name: $name"
    echo "Price USD: $price_usd"
    echo "Price IRR: $price_irr"
    echo "24h Change: $change"
    echo "Trend: $trend"
    echo "------------------------------"
}


# Add symbol to watchlist
add_symbol() {
    local symbol

    symbol=$(echo "$1" | tr '[:lower:]' '[:upper:]')

    if [[ ! "$symbol" =~ ^[A-Z0-9]+$ ]]; then
        echo "Invalid symbol."
        return 1
    fi

    if grep -qx "$symbol" "$SYMBOLS_FILE"; then
        echo "$symbol already exists."
        return 1
    fi

    if ! api_get "/api/crypto/$symbol" > /dev/null; then
        echo "Symbol not found or API error."
        return 1
    fi

    echo "$symbol" >> "$SYMBOLS_FILE"
    echo "$symbol added to watchlist."
}


# Delete symbol from watchlist
delete_symbol() {
    local symbol

    symbol=$(echo "$1" | tr '[:lower:]' '[:upper:]')

    if ! grep -qx "$symbol" "$SYMBOLS_FILE"; then
        echo "$symbol not found."
        return 1
    fi

    grep -vx "$symbol" "$SYMBOLS_FILE" > "$SYMBOLS_FILE.tmp"
    mv "$SYMBOLS_FILE.tmp" "$SYMBOLS_FILE"

    echo "$symbol removed from watchlist."
}


# Show watchlist
show_watchlist() {
    if [[ ! -s "$SYMBOLS_FILE" ]]; then
        echo "Watchlist is empty."
        return 0
    fi

    echo "========== WATCHLIST =========="

    while read -r symbol; do
        [[ -z "$symbol" ]] && continue

        history_file="$DB_DIR/$symbol.txt"

        if [[ -s "$history_file" ]]; then
            echo "$symbol: $(tail -n 1 "$history_file")"
        else
            echo "$symbol: No price history. Run epmarket -u"
        fi

    done < "$SYMBOLS_FILE"
}


# Update market data and save history
update_market() {
    if [[ ! -s "$SYMBOLS_FILE" ]]; then
        echo "Watchlist is empty."
        return 0
    fi

    while read -r symbol; do
        [[ -z "$symbol" ]] && continue

        echo "Updating $symbol..."

        crypto=$(api_get "/api/crypto/$symbol") || continue
        dollar=$(api_get "/api/dollar") || continue

        name=$(echo "$crypto" | jq -r '.name')
        price_usd=$(echo "$crypto" | jq -r '.price_usd')
        change=$(echo "$crypto" | jq -r '.change_24h')
        trend=$(echo "$crypto" | jq -r '.trend')
        rate=$(echo "$dollar" | jq -r '.rate')

        if [[ "$price_usd" == "null" || "$rate" == "null" ]]; then
            echo "Invalid data for $symbol."
            continue
        fi

        price_irr=$(awk -v p="$price_usd" -v r="$rate" \
            'BEGIN { printf "%.2f", p * r }')

        timestamp=$(date '+%Y-%m-%d %H:%M:%S')

        echo "$timestamp: $symbol/$name - $price_usd USD - $price_irr IRR - $change - $trend" \
            >> "$DB_DIR/$symbol.txt"

        echo "$symbol updated successfully."

    done < "$SYMBOLS_FILE"
	
    process_orders

    echo "Market update completed."
}

