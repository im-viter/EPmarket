
#!/bin/bash

# Show trading statement
show_statement() {
    if [[ ! -s "$TRADES_LOG" ]]; then
        echo "No trading history found."
        return 0
    fi

    awk -F' \\| ' '
    {
        type = $1
        sub(/^.*\] /, "", type)

        amount = $5
        profit = $6

        total++

        if (type == "BUY") {
            buys++
            buy_volume += amount
        }

        if (type == "SELL") {
            sells++
            sell_volume += amount

            if (profit != "N/A") {
                profit_total += profit

                if (profit > 0)
                    successful++
                else
                    unsuccessful++
            }
        }
    }

    END {
        echo = ""

        print "========== STATEMENT =========="
        print "Total trades: " total
        print "Buy trades: " buys
        print "Sell trades: " sells
        print "Total buy volume: " buy_volume " IRR"
        print "Total sell volume: " sell_volume " IRR"
        print "Realized Profit/Loss: " profit_total " IRR"

        closed = successful + unsuccessful

        if (closed > 0) {
            rate = (successful / closed) * 100
            printf "Success rate: %.2f%%\n", rate
        } else {
            print "Success rate: N/A (no completed sales)"
        }

        print "==============================="
    }
    ' "$TRADES_LOG"
}

