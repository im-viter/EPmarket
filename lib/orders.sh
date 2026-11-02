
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

