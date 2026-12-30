e_category 'ssd' "CONVERT(X'e1bb9420535344' USING utf8mb4)"
ec0=$e_ref
e_brand "CONVERT(X'4b696e6773746f6e' USING utf8mb4)"
eb0=$e_ref
y_check Draft0 client_o "catalog_draft($e_login,$ec0,$eb0,'GEAR','s11-demo-pcp-ssd-032591',CONVERT(X'4b696e6773746f6e2041343030' USING utf8mb4),'DEMO-PCP-SSD-032591','Standard',CONVERT(X'7b22696e74657266616365223a225341544120362e302047422f53222c2263617061636974795f6762223a3438307d' USING utf8mb4))" CREATED
es0=$made_y
e_receive $es0 0 20
e_category 'cpu' "CONVERT(X'42e1bb992078e1bbad206cc3bd' USING utf8mb4)"
ec1=$e_ref
e_brand "CONVERT(X'414d44' USING utf8mb4)"
eb1=$e_ref
y_check Draft1 client_o "catalog_draft($e_login,$ec1,$eb1,'GEAR','s11-demo-pcp-cpu-000001',CONVERT(X'414d442052797a656e2035203536303058' USING utf8mb4),'DEMO-PCP-CPU-000001','Standard',CONVERT(X'7b227464705f77223a36357d' USING utf8mb4))" CREATED
es1=$made_y
e_receive $es1 1 1
e_category 'motherboard' "CONVERT(X'426f206de1baa16368206368e1bba7' USING utf8mb4)"
ec2=$e_ref
e_brand "CONVERT(X'4d5349' USING utf8mb4)"
eb2=$e_ref
y_check Draft2 client_o "catalog_draft($e_login,$ec2,$eb2,'GEAR','s11-demo-pcp-mb-001342',CONVERT(X'4d5349204d4147204235353020544f4d414841574b' USING utf8mb4),'DEMO-PCP-MB-001342','Standard',CONVERT(X'7b22736f636b6574223a22414d34222c2272616d5f736c6f7473223a342c226d61785f72616d5f6762223a3132382c22666f726d5f666163746f72223a22415458227d' USING utf8mb4))" CREATED
es2=$made_y
e_receive $es2 2 15
e_category 'ram' "CONVERT(X'42e1bb99206e68e1bb9b2052414d' USING utf8mb4)"
ec3=$e_ref
e_brand "CONVERT(X'436f7273616972' USING utf8mb4)"
eb3=$e_ref
y_check Draft3 client_o "catalog_draft($e_login,$ec3,$eb3,'GEAR','s11-demo-pcp-ram-005591',CONVERT(X'436f72736169722056656e6765616e6365204c5058203136204742' USING utf8mb4),'DEMO-PCP-RAM-005591','Standard',CONVERT(X'7b22737469636b735f7065725f6b6974223a322c2267625f7065725f737469636b223a387d' USING utf8mb4))" CREATED
es3=$made_y
e_receive $es3 3 20
e_category 'gpu' "CONVERT(X'4361726420c491e1bb932068e1bb8d61' USING utf8mb4)"
ec4=$e_ref
y_check Draft4 client_o "catalog_draft($e_login,$ec4,$eb2,'GEAR','s11-demo-pcp-gpu-016914',CONVERT(X'4d5349204765466f7263652052545820333036302056656e74757320325820313247' USING utf8mb4),'DEMO-PCP-GPU-016914','Standard',CONVERT(X'7b226c656e6774685f6d6d223a3233357d' USING utf8mb4))" CREATED
es4=$made_y
e_receive $es4 4 2
e_category 'psu' "CONVERT(X'42e1bb99206e6775e1bb936e' USING utf8mb4)"
ec5=$e_ref
y_check Draft5 client_o "catalog_draft($e_login,$ec5,$eb3,'GEAR','s11-demo-pcp-psu-022583',CONVERT(X'436f727361697220524d3735306520283230323329' USING utf8mb4),'DEMO-PCP-PSU-022583','Standard',CONVERT(X'7b22776174746167655f77223a3735307d' USING utf8mb4))" CREATED
es5=$made_y
e_receive $es5 5 20
e_category 'case' "CONVERT(X'56e1bb8f206dc3a179' USING utf8mb4)"
ec6=$e_ref
y_check Draft6 client_o "catalog_draft($e_login,$ec6,$eb3,'GEAR','s11-demo-pcp-case-025264',CONVERT(X'436f727361697220343030304420416972666c6f77' USING utf8mb4),'DEMO-PCP-CASE-025264','Standard',CONVERT(X'7b7d' USING utf8mb4))" CREATED
es6=$made_y
e_category 'cpu-cooler' "CONVERT(X'54e1baa36e206e6869e1bb877420435055' USING utf8mb4)"
ec7=$e_ref
e_brand "CONVERT(X'436f6f6c6572204d6173746572' USING utf8mb4)"
eb7=$e_ref
y_check Draft7 client_o "catalog_draft($e_login,$ec7,$eb7,'GEAR','s11-demo-pcp-cool-030556',CONVERT(X'436f6f6c6572204d61737465722048797065722032313220426c61636b2045646974696f6e' USING utf8mb4),'DEMO-PCP-COOL-030556','Standard',CONVERT(X'7b7d' USING utf8mb4))" CREATED
es7=$made_y
e_receive $es7 7 6
e_category 'case-fan' "CONVERT(X'5175e1baa174207468c3b96e67206dc3a179' USING utf8mb4)"
ec8=$e_ref
y_check Draft8 client_o "catalog_draft($e_login,$ec8,NULL,'GEAR','s11-demo-pcp-fan-041929',CONVERT(X'4152435449432050313220352d5061636b' USING utf8mb4),'DEMO-PCP-FAN-041929','Standard',CONVERT(X'7b226469616d657465725f6d6d223a3132307d' USING utf8mb4))" CREATED
es8=$made_y
e_receive $es8 8 1
e_brand "CONVERT(X'496e74656c' USING utf8mb4)"
eb9=$e_ref
y_check Draft9 client_o "catalog_draft($e_login,$ec1,$eb9,'GEAR','s11-demo-pcp-cpu-000003',CONVERT(X'496e74656c20436f72652069372d31333730304b' USING utf8mb4),'DEMO-PCP-CPU-000003','Standard',CONVERT(X'7b227464705f77223a3132357d' USING utf8mb4))" CREATED
es9=$made_y
e_receive $es9 9 4
y_check Draft10 client_o "catalog_draft($e_login,$ec2,$eb2,'GEAR','s11-demo-pcp-mb-001343',CONVERT(X'4d534920423535302d412050524f' USING utf8mb4),'DEMO-PCP-MB-001343','Standard',CONVERT(X'7b22736f636b6574223a22414d34222c2272616d5f736c6f7473223a342c226d61785f72616d5f6762223a3132382c22666f726d5f666163746f72223a22415458227d' USING utf8mb4))" CREATED
es10=$made_y
e_receive $es10 10 20
y_check Draft11 client_o "catalog_draft($e_login,$ec3,$eb3,'GEAR','s11-demo-pcp-ram-005592',CONVERT(X'436f72736169722056656e6765616e6365205247422050726f203332204742' USING utf8mb4),'DEMO-PCP-RAM-005592','Standard',CONVERT(X'7b22737469636b735f7065725f6b6974223a322c2267625f7065725f737469636b223a31367d' USING utf8mb4))" CREATED
es11=$made_y
y_check Draft12 client_o "catalog_draft($e_login,$ec4,$eb2,'GEAR','s11-demo-pcp-gpu-017181',CONVERT(X'4d534920526164656f6e2052582036363030204d454348203258203847' USING utf8mb4),'DEMO-PCP-GPU-017181','Standard',CONVERT(X'7b226c656e6774685f6d6d223a3233357d' USING utf8mb4))" CREATED
es12=$made_y
e_receive $es12 12 9
e_brand "CONVERT(X'53616d73756e67' USING utf8mb4)"
eb13=$e_ref
y_check Draft13 client_o "catalog_draft($e_login,$ec0,$eb13,'GEAR','s11-demo-pcp-ssd-032523',CONVERT(X'53616d73756e67203937302045766f20506c7573' USING utf8mb4),'DEMO-PCP-SSD-032523','Standard',CONVERT(X'7b22696e74657266616365223a224d2e32205043494520332e30205834222c22666f726d5f666163746f72223a224d2e322d32323830222c2263617061636974795f6762223a313030307d' USING utf8mb4))" CREATED
es13=$made_y
e_receive $es13 13 4
y_check Draft14 client_o "catalog_draft($e_login,$ec5,$eb3,'GEAR','s11-demo-pcp-psu-022584',CONVERT(X'436f727361697220524d3835307820283230323129' USING utf8mb4),'DEMO-PCP-PSU-022584','Standard',CONVERT(X'7b22776174746167655f77223a3835307d' USING utf8mb4))" CREATED
es14=$made_y
e_brand "CONVERT(X'4e5a5854' USING utf8mb4)"
eb15=$e_ref
y_check Draft15 client_o "catalog_draft($e_login,$ec6,$eb15,'GEAR','s11-demo-pcp-case-025265',CONVERT(X'4e5a585420483520466c6f77' USING utf8mb4),'DEMO-PCP-CASE-025265','Standard',CONVERT(X'7b7d' USING utf8mb4))" CREATED
es15=$made_y
e_receive $es15 15 1
y_check Draft16 client_o "catalog_draft($e_login,$ec7,$eb7,'GEAR','s11-demo-pcp-cool-030557',CONVERT(X'436f6f6c6572204d6173746572204d41535445524c4951554944204d4c3234304c20524742205632' USING utf8mb4),'DEMO-PCP-COOL-030557','Standard',CONVERT(X'7b7d' USING utf8mb4))" CREATED
es16=$made_y
e_receive $es16 16 9
y_check Draft17 client_o "catalog_draft($e_login,$ec8,NULL,'GEAR','s11-demo-pcp-fan-041867',CONVERT(X'4e6f63747561204e462d4131327832352050574d206368726f6d61782e626c61636b2e73776170' USING utf8mb4),'DEMO-PCP-FAN-041867','Standard',CONVERT(X'7b226469616d657465725f6d6d223a3132307d' USING utf8mb4))" CREATED
es17=$made_y
e_receive $es17 17 4
e_category 'hdd' "CONVERT(X'e1bb9420484444' USING utf8mb4)"
ec18=$e_ref
e_brand "CONVERT(X'47454152204c4142' USING utf8mb4)"
eb18=$e_ref
y_check Draft18 client_o "catalog_draft($e_login,$ec18,$eb18,'GEAR','s11-demo-lab-hdd-001',CONVERT(X'48444420534154412032205442' USING utf8mb4),'DEMO-LAB-HDD-001','Standard',CONVERT(X'7b22696e74657266616365223a225341544120362047422f53222c22666f726d5f666163746f72223a22332e355f494e222c2263617061636974795f6762223a323030307d' USING utf8mb4))" CREATED
es18=$made_y
e_receive $es18 18 15
y_check Draft19 client_o "catalog_draft($e_login,$ec18,$eb18,'GEAR','s11-demo-lab-hdd-002',CONVERT(X'48444420534154412034205442' USING utf8mb4),'DEMO-LAB-HDD-002','Standard',CONVERT(X'7b22696e74657266616365223a225341544120362047422f53222c22666f726d5f666163746f72223a22332e355f494e222c2263617061636974795f6762223a343030307d' USING utf8mb4))" CREATED
es19=$made_y
e_receive $es19 19 20
e_category 'network-card' "CONVERT(X'43617264206de1baa16e67' USING utf8mb4)"
ec20=$e_ref
y_check Draft20 client_o "catalog_draft($e_login,$ec20,$eb18,'GEAR','s11-demo-lab-net-001',CONVERT(X'43617264206de1baa16e67205043496520322e3520476245' USING utf8mb4),'DEMO-LAB-NET-001','Standard',CONVERT(X'7b226e6574776f726b5f74797065223a2245544845524e4554222c22696e74657266616365223a2250434945222c22737570706f727465645f6f73223a5b2257494e3131222c224c494e5558225d2c22737570706f727465645f736c6f745f73697a6573223a5b225831222c225834222c225838222c22583136225d2c226c656e6774685f6d6d223a3131302c226865696768745f6d6d223a36352c22746869636b6e6573735f6d6d223a31382c22627261636b65745f70726f66696c6573223a5b2246554c4c222c224c4f57225d2c2265746865726e65745f6d627073223a323530307d' USING utf8mb4))" CREATED
es20=$made_y
e_receive $es20 20 20
y_check Draft21 client_o "catalog_draft($e_login,$ec20,$eb18,'GEAR','s11-demo-lab-net-002',CONVERT(X'436172642057692d46692036202b20426c7565746f6f746820352e33' USING utf8mb4),'DEMO-LAB-NET-002','Standard',CONVERT(X'7b226e6574776f726b5f74797065223a22574946495f4254222c22696e74657266616365223a224d2e32222c22737570706f727465645f6f73223a5b2257494e3131222c224c494e5558225d2c226d325f6b6579223a2245222c226d325f73697a65223a2232323330222c227369676e616c5f696e74657266616365223a2250434945202b20555342222c22626c7565746f6f74685f76657273696f6e223a22352e33222c22626c7565746f6f74685f686561646572223a22494e5445524e414c20555342222c22776966695f7374616e64617264223a223830322e31314158222c2262616e64735f67687a223a5b322e342c355d2c22616e74656e6e615f726571756972656d656e7473223a5b2245585445524e414c225d7d' USING utf8mb4))" CREATED
es21=$made_y
e_category 's11-meal' "CONVERT(X'4dc3b36e206368c3ad6e68' USING utf8mb4)"
ec22=$e_ref
e_brand "CONVERT(X'42e1babf702047454152' USING utf8mb4)"
eb22=$e_ref
y_check Draft22 client_o "catalog_draft($e_login,$ec22,$eb22,'FOOD','s11-demo-food-rice-01',CONVERT(X'43c6a16d2067c3a0206ec6b0e1bb9b6e67' USING utf8mb4),'DEMO-FOOD-RICE-01','Standard',CONVERT(X'7b22706f7274696f6e223a22312068e1bb9970222c227765696768745f67223a3335307d' USING utf8mb4))" CREATED
es22=$made_y
y_check Live22 client_o "catalog_status($e_login,$es22,1,'LIVE','35000')" CHANGED/2
e_receive $es22 22 24
y_check Draft23 client_o "catalog_draft($e_login,$ec22,$eb22,'FOOD','s11-demo-food-bread-01',CONVERT(X'42c3a16e68206dc3ac2062c3b2' USING utf8mb4),'DEMO-FOOD-BREAD-01','Standard',CONVERT(X'7b22706f7274696f6e223a223120e1bb95222c227765696768745f67223a3232307d' USING utf8mb4))" CREATED
es23=$made_y
y_check Live23 client_o "catalog_status($e_login,$es23,1,'LIVE','29000')" CHANGED/2
e_receive $es23 23 16
e_category 's11-side' "CONVERT(X'c4826e206e68e1bab9' USING utf8mb4)"
ec24=$e_ref
y_check Draft24 client_o "catalog_draft($e_login,$ec24,$eb22,'FOOD','s11-demo-food-fries-01',CONVERT(X'4b686f61692074c3a27920636869c3aa6e' USING utf8mb4),'DEMO-FOOD-FRIES-01','Standard',CONVERT(X'7b22706f7274696f6e223a2231207068e1baa76e222c227765696768745f67223a3135307d' USING utf8mb4))" CREATED
es24=$made_y
y_check Live24 client_o "catalog_status($e_login,$es24,1,'LIVE','19000')" CHANGED/2
e_receive $es24 24 20
e_category 's11-drink' "CONVERT(X'c490e1bb932075e1bb916e67' USING utf8mb4)"
ec25=$e_ref
y_check Draft25 client_o "catalog_draft($e_login,$ec25,$eb22,'FOOD','s11-demo-food-tea-01',CONVERT(X'5472c3a020c491c3a06f' USING utf8mb4),'DEMO-FOOD-TEA-01','Standard',CONVERT(X'7b22766f6c756d655f6d6c223a3530302c22696365223a227475e1bbb3206368e1bb8d6e227d' USING utf8mb4))" CREATED
es25=$made_y
y_check Live25 client_o "catalog_status($e_login,$es25,1,'LIVE','15000')" CHANGED/2
e_receive $es25 25 18
y_check Draft26 client_o "catalog_draft($e_login,$ec25,$eb22,'FOOD','s11-demo-food-tea-02',CONVERT(X'5472c3a02074e1baaf63' USING utf8mb4),'DEMO-FOOD-TEA-02','Standard',CONVERT(X'7b22766f6c756d655f6d6c223a3430302c22696365223a227475e1bbb3206368e1bb8d6e227d' USING utf8mb4))" CREATED
es26=$made_y
y_check Live26 client_o "catalog_status($e_login,$es26,1,'LIVE','12000')" CHANGED/2
e_receive $es26 26 15
y_check Draft27 client_o "catalog_draft($e_login,$ec25,$eb22,'FOOD','s11-demo-food-soda-01',CONVERT(X'536f6461206368616e68' USING utf8mb4),'DEMO-FOOD-SODA-01','Standard',CONVERT(X'7b22766f6c756d655f6d6c223a3435307d' USING utf8mb4))" CREATED
es27=$made_y
y_check Live27 client_o "catalog_status($e_login,$es27,1,'LIVE','18000')" CHANGED/2
e_receive $es27 27 12
e_category 's11-combo' "CONVERT(X'436f6d626f' USING utf8mb4)"
ec28=$e_ref
y_check Draft28 y_client "combo_draft($e_login,$ec28,'s11-demo-food-combo-01',CONVERT(X'436f6d626f2043c6a16d2067c3a0202b205472c3a020c491c3a06f' USING utf8mb4),'DEMO-FOOD-COMBO-01',0,'[{\"sku_id\":$es22,\"quantity\":1},{\"sku_id\":$es25,\"quantity\":1}]')" CREATED
es28=$made_y
y_check Live28 y_client "combo_status($e_login,$es28,1,'LIVE','45000')" CHANGED/2
y_check Draft29 y_client "combo_draft($e_login,$ec28,'s11-demo-food-combo-02',CONVERT(X'436f6d626f20c490c3b4692062e1baa16e' USING utf8mb4),'DEMO-FOOD-COMBO-02',0,'[{\"sku_id\":$es23,\"quantity\":2},{\"sku_id\":$es24,\"quantity\":1},{\"sku_id\":$es25,\"quantity\":2}]')" CREATED
es29=$made_y
y_check Live29 y_client "combo_status($e_login,$es29,1,'LIVE','99000')" CHANGED/2
e_category 's11-pc' "CONVERT(X'5043206e677579c3aa6e2062e1bb99' USING utf8mb4)"
ec30=$e_ref
y_check Draft30 client_o "catalog_draft($e_login,$ec30,$eb18,'GEAR','s11-demo-shop-pc-01',CONVERT(X'50432041746c617320e280a2204f6666696365' USING utf8mb4),'DEMO-SHOP-PC-01','Standard',CONVERT(X'7b22637075223a2236206e68c3a26e222c2272616d5f6762223a31362c227373645f6762223a3531322c226772617068696373223a2254c3ad63682068e1bba370227d' USING utf8mb4))" CREATED
es30=$made_y
y_check Live30 client_o "catalog_status($e_login,$es30,1,'LIVE','10990000')" CHANGED/2
e_receive $es30 30 5
y_check Draft31 client_o "catalog_draft($e_login,$ec30,$eb18,'GEAR','s11-demo-shop-pc-02',CONVERT(X'50432041746c617320e280a22047616d696e67' USING utf8mb4),'DEMO-SHOP-PC-02','Standard',CONVERT(X'7b22637075223a2238206e68c3a26e222c2272616d5f6762223a33322c227373645f6762223a313030302c227672616d5f6762223a387d' USING utf8mb4))" CREATED
es31=$made_y
y_check Live31 client_o "catalog_status($e_login,$es31,1,'LIVE','21990000')" CHANGED/2
e_receive $es31 31 3
e_category 's11-phone' "CONVERT(X'c49069e1bb876e2074686fe1baa169' USING utf8mb4)"
ec32=$e_ref
y_check Draft32 client_o "catalog_draft($e_login,$ec32,$eb18,'GEAR','s11-demo-shop-phone-01',CONVERT(X'4e6f7661204d696e6920354720e280a220313238204742' USING utf8mb4),'DEMO-SHOP-PHONE-01','Standard',CONVERT(X'7b2272616d5f6762223a362c2273746f726167655f6762223a3132382c22636f6c6f72223a22c490656e222c22626174746572795f6d6168223a353030307d' USING utf8mb4))" CREATED
es32=$made_y
y_check Live32 client_o "catalog_status($e_login,$es32,1,'LIVE','5490000')" CHANGED/2
e_receive $es32 32 10
y_check Draft33 client_o "catalog_draft($e_login,$ec32,$eb18,'GEAR','s11-demo-shop-phone-02',CONVERT(X'4e6f766120506c757320354720e280a220323536204742' USING utf8mb4),'DEMO-SHOP-PHONE-02','Standard',CONVERT(X'7b2272616d5f6762223a382c2273746f726167655f6762223a3235362c22636f6c6f72223a2242e1baa163222c22626174746572795f6d6168223a353530307d' USING utf8mb4))" CREATED
es33=$made_y
y_check Live33 client_o "catalog_status($e_login,$es33,1,'LIVE','7990000')" CHANGED/2
e_receive $es33 33 8
e_category 's11-tech' "CONVERT(X'5068e1bba5206b69e1bb876e2063c3b46e67206e6768e1bb87' USING utf8mb4)"
ec34=$e_ref
y_check Draft34 client_o "catalog_draft($e_login,$ec34,$eb18,'GEAR','s11-demo-shop-hub-01',CONVERT(X'487562205553422d4320362074726f6e672031' USING utf8mb4),'DEMO-SHOP-HUB-01','Standard',CONVERT(X'7b22706f727473223a5b2248444d49222c225553422d4120c3972032222c225553422d43205044222c225344222c226d6963726f5344225d2c22706f7765725f64656c69766572795f77223a3130307d' USING utf8mb4))" CREATED
es34=$made_y
y_check Live34 client_o "catalog_status($e_login,$es34,1,'LIVE','490000')" CHANGED/2
e_receive $es34 34 15
y_check Draft35 client_o "catalog_draft($e_login,$ec34,$eb18,'GEAR','s11-demo-shop-charge-01',CONVERT(X'53e1baa1632047614e2036352057' USING utf8mb4),'DEMO-SHOP-CHARGE-01','Standard',CONVERT(X'7b22706f7765725f77223a36352c22706f727473223a5b225553422d4320c3972032222c225553422d41225d7d' USING utf8mb4))" CREATED
es35=$made_y
y_check Live35 client_o "catalog_status($e_login,$es35,1,'LIVE','590000')" CHANGED/2
e_receive $es35 35 12
e_category 's11-gaming' "CONVERT(X'5068e1bba5206b69e1bb876e2067616d696e67' USING utf8mb4)"
ec36=$e_ref
y_check Draft36 client_o "catalog_draft($e_login,$ec36,$eb18,'GEAR','s11-demo-shop-mouse-01',CONVERT(X'436875e1bb99742067616d696e672050756c7365204d31' USING utf8mb4),'DEMO-SHOP-MOUSE-01','Standard',CONVERT(X'7b226470695f6d6178223a31363030302c22706f6c6c696e675f687a223a313030302c227765696768745f67223a36357d' USING utf8mb4))" CREATED
es36=$made_y
y_check Live36 client_o "catalog_status($e_login,$es36,1,'LIVE','690000')" CHANGED/2
e_receive $es36 36 12
y_check Draft37 client_o "catalog_draft($e_login,$ec36,$eb18,'GEAR','s11-demo-shop-key-01',CONVERT(X'42c3a06e207068c3ad6d2063c6a120466c7578203735' USING utf8mb4),'DEMO-SHOP-KEY-01','Standard',CONVERT(X'7b226c61796f7574223a22373525222c22737769746368223a224c696e656172222c22686f745f73776170223a747275657d' USING utf8mb4))" CREATED
es37=$made_y
y_check Live37 client_o "catalog_status($e_login,$es37,1,'LIVE','1290000')" CHANGED/2
e_receive $es37 37 7
