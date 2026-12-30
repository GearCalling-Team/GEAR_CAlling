h_logins() {
  make_login iam_api /tmp/iam-api.cnf
  make_login session_api /tmp/session-api.cnf
  make_login catalog_api /tmp/catalog-api.cnf
  make_login cart_api /tmp/cart-api.cnf
  make_login receipt_api /tmp/receipt.cnf
  make_login stock_api /tmp/stock-api.cnf
  make_login order_api /tmp/order-api.cnf
  make_login checkout_api /tmp/checkout-api.cnf
  make_login party_api /tmp/party-api.cnf
}
stage=I2F_service
cd /i2/routines
db <owners.inc
db <iam.sql
sql <legacy.inc
sql <sp43.inc
h_logins
for name in 10_receipt 11_movement 12_orders 13_checkout 14_party 15_cart 16_catalog 17_sessions 18_iam; do
 stage=I2F_$name
 db <"$name.inc"
 db <"${name}_grants.inc"
done
stage=I2F_frame
for file in 02_builder.sql 03_operations.sql 04_catalog.sql; do db <"$file"; done
for name in builder social play; do make_login "s_${name}_api" "/tmp/s-$name.cnf"; done
for name in member mail auth; do make_login "u_${name}_api" "/tmp/u-$name.cnf"; done
for name in w_login w_link; do make_login "${name}_api" "/tmp/u-$name.cnf"; done
make_login y_catalog_api /tmp/y.cnf
for file in writes identity social catalog; do
 stage=I2F_$file
 db <"$file.sql"
 db <"$file-grants.inc"
done
for name in e4 e5 e6; do make_login "${name}_api" "/tmp/$name.cnf"; done
for file in coupon market mapping; do stage=I2F_$file; db <"$file.sql"; done
cd /tmp
