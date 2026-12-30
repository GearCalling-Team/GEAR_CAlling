stage=I5B_install
make_login i4_self_api /tmp/self4.cnf
make_login i4_shop_api /tmp/shop4.cnf
db </kit/install/candidate.sql
make_login i4c_read_api /tmp/i4cr.cnf
make_login i4c_edit_api /tmp/i4cw.cnf
db </kit/install/room.sql
make_login i4d_api /tmp/i4d.cnf
db </kit/install/status.sql
make_login i4f_api /tmp/i4f.cnf
db </kit/install/reports.sql
make_login i4g_write_api /tmp/i4gw.cnf
make_login i4g_read_api /tmp/i4gr.cnf
db </kit/install/orders.sql
make_login i4h_read_api /tmp/i4hr.cnf
make_login i4h_clone_api /tmp/i4hw.cnf
db </kit/install/builder.sql
make_login i4i_api /tmp/i4i.cnf
db </kit/install/game.sql
make_login i4k_api /tmp/i4k.cnf
db </kit/install/categories.sql
make_login i4l_api /tmp/i4l.cnf
db </kit/install/roles.sql
make_login i4m_api /tmp/i4m.cnf
db </kit/install/delivery.sql
make_login i4n_api /tmp/i4n.cnf
db </kit/install/preview.sql
make_login i5a_api /tmp/i5a.cnf
db </kit/install/consume.sql
new5b="'i4_self_api','i4_shop_api','i4c_read_api','i4c_edit_api','i4d_api','i4f_api','i4g_write_api','i4g_read_api','i4h_read_api','i4h_clone_api','i4i_api','i4k_api','i4l_api','i4m_api','i4n_api','i5a_api'"
owners5b="'i4_self_owner','i4_shop_owner','i4c_read_owner','i4c_edit_owner','i4d_owner','i4f_owner','i4g_flow','i4g_read','i4h_read','i4h_clone','i4i_owner','i4k_owner','i4l_owner','i4m_owner','i4n_owner'"
extra5b="'gear_read_lab','gear_room_lab','gear_status_lab','gear_reports_lab','gear_ops_lab','gear_pc_lab','gear_game_lab','gear_iam_lab','gear_delivery_lab'"
schemas5b="'gear_read_lab','gear_room_lab','gear_status_lab','gear_reports_lab','gear_ops_lab','gear_pc_lab','gear_game_lab','gear_iam_lab','gear_delivery_lab','gear_calling_dev','gear_service','gear_frame','gear_write','gear_identity','ops005_lab'"
