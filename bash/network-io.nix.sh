
jsonrpc() {
    method=
    params=
    while [ $# -gt 0 ]; do
        case $1 in
            *=*)
                echo got arg $1
                ;;

            *)
                if [ "x$method" = "x" ]; then
                    method=$1
                elif [ $# -eq 1 ]; then
                    echo 'using param as-is'
                    params="$1"
                    break
                fi
                ;;
        esac
        shift
    done

    echo method $method
    echo params $params

    if [ "x$params" = "x" ]; then
        params='[]'
    else 
        :
    fi

    PAYLOAD="{\"jsonrpc\": \"2.0\", \"id\": 0, \"method\": \"$method\", \"params\": $params}"
    echo curl -vv -H 'Content-Type: application/json' $JSONRPC_HOST/ -d"$PAYLOAD"
    curl -vv -H 'Content-Type: application/json' $JSONRPC_HOST/ -d"$PAYLOAD"
}

