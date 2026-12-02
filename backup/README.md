# Backup config lama

Config sebelum ada rantai IP asli (limit IP xray):

- `haproxy.cfg` — versi fodder/Haproxy sebelum shim 10111/10115-10118
- `xray.conf` — versi fodder/nginx sebelum real_ip CF-Connecting-IP

Kalau mau balik ke perilaku lama, salin kedua file ini menimpa file di
fodder/Haproxy dan fodder/nginx, lalu jalankan update/install ulang.
