declare -A actor token cart rev buy
call8(){
 mysql --defaults-file="/tmp/$1.cnf" --batch --raw --skip-column-names --connect-timeout=5 <<<"CALL gear_service.$2;"
}
check8(){
 local got
 got=$(call8 "$2" "$4") || die "$1 SQL failed"
 if [[ $3 == CREATED ]]; then
  [[ $got =~ ^CREATED/([1-9][0-9]*)$ ]] || die "$1 expected CREATED got $got"
  created=${BASH_REMATCH[1]}
 else
  [[ $got == "$3" ]] || die "$1 expected $3 got $got"
 fi
 echo "E8 $1 PASS"
}
version8(){ sql -e "SELECT version FROM inventory WHERE sku_id=$cpu"; }
stock(){ expect Stock8 "SELECT on_hand FROM inventory WHERE sku_id=$cpu" "$1"; }
winner8(){
 if [[ $1 =~ ^CREATED/([1-9][0-9]*)$ && $2 == STOCK_RANGE ]]; then
  winner=left8; loser=right8; order8=${1#*/}
 elif [[ $2 =~ ^CREATED/([1-9][0-9]*)$ && $1 == STOCK_RANGE ]]; then
  winner=right8; loser=left8; order8=${2#*/}
 else die "Checkout results $1 / $2"; fi
}
