TOKEN_FILE="/tmp/epmarket.token"

# ثبت خطاها
log_error() {
    echo "[$(date '+%F %T')] $1" >> "$ERROR_LOG"
}

# دریافت توکن
get_token() {
    echo "Getting API token..." >&2

    sleep 2

    response=$(curl -sS -w '\n%{http_code}' \
        -X POST \
        -H "User-Agent: Penguin-Client" \
        "$API_URL/api/login")

    status="${response##*$'\n'}"
    body="${response%$'\n'*}"

    if [[ "$status" == "200" ]]; then
        token=$(echo "$body" | jq -er '.token // empty')

        if [[ -n "$token" ]]; then
            echo "$token" > "$TOKEN_FILE"
            chmod 600 "$TOKEN_FILE"
            echo "Token saved." >&2
            return 0
        fi
    fi

    log_error "Login failed: HTTP $status"
    echo "Could not get API token." >&2
    return 1
}

# ارسال درخواست GET به API
api_get() {
    local endpoint="$1"
    local token
    local response body status
    local attempts=0
    local refreshed=0

    # اگر توکن وجود ندارد، دریافتش کن
    if [[ ! -s "$TOKEN_FILE" ]]; then
        get_token || return 1
    fi

    token=$(cat "$TOKEN_FILE")

    while (( attempts < 3 )); do
        sleep 2

        response=$(curl -sS -w '\n%{http_code}' \
            -H "User-Agent: Penguin-Client" \
            -H "X-Token: $token" \
            "$API_URL$endpoint")

        status="${response##*$'\n'}"
        body="${response%$'\n'*}"

        case "$status" in
            200)
                echo "$body"
                return 0
                ;;

            401)
                if (( refreshed == 0 )); then
                    rm -f "$TOKEN_FILE"
                    get_token || return 1
                    token=$(cat "$TOKEN_FILE")
                    refreshed=1
                    continue
                fi

                log_error "Unauthorized: $endpoint"
                return 1
                ;;

            429)
                log_error "Rate limit: $endpoint"
                sleep 2
                ;;

            500|502|503|504)
                log_error "Server error HTTP $status: $endpoint"
                ;;

            *)
                log_error "HTTP $status: $endpoint"
                echo "API request failed: HTTP $status" >&2
                return 1
                ;;
        esac

        ((attempts++))
    done

    echo "API request failed after 3 attempts." >&2
    return 1
}
