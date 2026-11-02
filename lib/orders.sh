
#!/bin/bash

# Create a conditional order
create_order() {
    local symbol="$1"
    local min_price="$2"
    local max_price="$3"
    local amount="$4"

    symbol=$(echo "$symbol" | tr '[:lower:]' '[:upper:]')

    if [[ ! "$symbol" =~ ^[A-Z0-9]+$ ]] ||
       [[ ! "$min_price" =~ ^[0-9]+([.][0-9]+)?$ ]] ||
       [[ ! "$max_price" =~ ^[0-9]+([.][0-9]+)?$ ]] ||
       [[ ! "$amount" =~ ^[0-9]+([.][0-9]+)?$ ]]; then
        echo "Invalid order parameters."
        return 1
    fi

    if ! awk -v min="$min_price" -v max="$max_price" \
        'BEGIN {exit !(min < max)}'; then
        echo "MIN price must be lower than MAX price."
        return 1
    fi

    if ! awk -v a="$amount" 'BEGIN {exit !(a > 0)}'; then
        echo "Amount must be greater than zero."
        return 1
    fi

    echo "$symbol|$min_price|$max_price|$amount|ACTIVE" >> "$ORDERS_FILE"

    echo "Order created successfully."
    echo "Symbol: $symbol"
    echo "Buy below: $min_price USD"
    echo "Sell above: $max_price USD"
    echo "Buy amount: $amount IRR"
}


# Check and execute active orders
process_orders() {
    [[ -s "$ORDERS_FILE" ]] || return 0

    local tmp="$ORDERS_FILE.tmp"
    local symbol min_price max_price amount status
    local crypto price

    : > "$tmp"

    while IFS='|' read -r symbol min_price max_price amount status; do

        if [[ "$status" != "ACTIVE" ]]; then
            echo "$symbol|$min_price|$max_price|$amount|$status" >> "$tmp"
            continue
        fi

        crypto=$(api_get "/api/crypto/$symbol") || {
            echo "$symbol|$min_price|$max_price|$amount|ACTIVE" >> "$tmp"
            continue
        }

        price=$(echo "$crypto" | jq -r '.price_usd')

        if [[ ! "$price" =~ ^[0-9]+([.][0-9]+)?$ ]]; then
            echo "$symbol|$min_price|$max_price|$amount|ACTIVE" >> "$tmp"
            continue
        fi

        # Automatic BUY
        if awk -v p="$price" -v min="$min_price" \
            'BEGIN {exit !(p <= min)}'; then

            if buy_asset "$symbol" "$amount"; then
                echo "Automatic BUY executed: $symbol"
                wall "EPMarket: Automatic BUY order executed for $symbol"
                echo "$symbol|$min_price|$max_price|$amount|BOUGHT" >> "$tmp"
            else
                echo "$symbol|$min_price|$max_price|$amount|ACTIVE" >> "$tmp"
            fi

        # Automatic SELL
        elif awk -v p="$price" -v max="$max_price" \
            'BEGIN {exit !(p >= max)}'; then

            if sell_asset "$symbol"; then
                echo "Automatic SELL executed: $symbol"
                wall "EPMarket: Automatic SELL order executed for $symbol"
                echo "$symbol|$min_price|$max_price|$amount|SOLD" >> "$tmp"
            else
                echo "$symbol|$min_price|$max_price|$amount|ACTIVE" >> "$tmp"
            fi

        else
            echo "$symbol|$min_price|$max_price|$amount|ACTIVE" >> "$tmp"
        fi

    done < "$ORDERS_FILE"

    mv "$tmp" "$ORDERS_FILE"
}

