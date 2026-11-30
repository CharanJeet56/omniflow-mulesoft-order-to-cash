-- 02-seed.sql : sample inventory for a made-up apparel retailer
INSERT INTO omniflow.inventory (sku, product_name, warehouse, on_hand, reserved, unit_price) VALUES
  ('OMNI-TEE-BLK-M',   'Classic Tee Black M',        'HYD-01', 120,  0,  799.00),
  ('OMNI-TEE-WHT-L',   'Classic Tee White L',        'HYD-01',  80,  5,  799.00),
  ('OMNI-JNS-IND-32',  'Slim Jeans Indigo 32',       'HYD-01',  45,  0, 2499.00),
  ('OMNI-JNS-BLK-34',  'Slim Jeans Black 34',        'BLR-02',  30,  2, 2599.00),
  ('OMNI-JKT-DNM-L',   'Denim Jacket L',             'BLR-02',  12,  0, 3999.00),
  ('OMNI-SHR-OXF-M',   'Oxford Shirt M',             'HYD-01',  60,  0, 1499.00),
  ('OMNI-CAP-RED-OS',  'Logo Cap Red',               'HYD-01', 200, 10,  499.00),
  ('OMNI-BLT-BRN-90',  'Leather Belt Brown 90',      'BLR-02',  25,  0,  999.00),
  ('OMNI-SCK-GRY-3P',  'Socks Grey 3-pack',          'HYD-01', 300,  0,  349.00),
  ('OMNI-HOD-NVY-XL',  'Hoodie Navy XL',             'HYD-01',   0,  0, 1999.00)   -- out of stock on purpose
ON CONFLICT (sku) DO NOTHING;
