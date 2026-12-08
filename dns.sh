#!/bin/bash

echo "[+] Konfigurasi IP static ens33 (192.168.30.10/24)..."
cat << 'EOF' > /etc/network/interfaces
source /etc/network/interfaces.d/*

# The loopback network interface
auto lo
iface lo inet loopback

# The primary network interface
auto ens33
iface ens33 inet static
	address 192.168.30.10/24
	gateway 192.168.30.1
EOF

/etc/init.d/networking restart

echo "[+] Update repositori dan instal paket DNS..."
apt update && apt install -y bind9 bind9utils dnsutils

echo "[+] Menyalin file zona di /etc/bind..."
cp /etc/bind/db.local /etc/bind/db.lab
cp /etc/bind/db.127 /etc/bind/db.192

echo "[+] Menulis konfigurasi /etc/bind/named.conf..."
cat << 'EOF' > /etc/bind/named.conf
include "/etc/bind/named.conf.options";
include "/etc/bind/named.conf.local";
include "/etc/bind/named.conf.default-zones";

zone "lab-smk.xyz" {
	type master;
	file "/etc/bind/db.lab";
};

zone "30.168.192.in-addr.arpa" {
	type master;
	file "/etc/bind/db.192";
};
EOF

echo "[+] Menulis /etc/bind/db.lab..."
cat << 'EOF' > /etc/bind/db.lab
;
; BIND data file for lab-smk.xyz
;
$TTL	604800
@	IN	SOA	lab-smk.xyz. root.lab-smk.xyz. (
			      2		; Serial
			 604800		; Refresh
			  86400		; Retry
			2419200		; Expire
			 604800 )	; Negative Cache TTL
;
@	IN	NS	lab-smk.xyz.
@	IN	A	192.168.30.10
@	IN	MX 10	mail.lab-smk.xyz.
www	IN	A	192.168.30.10
monitor	IN	A	192.168.30.10
mail	IN	A	192.168.30.10
EOF

echo "[+] Menulis /etc/bind/db.192..."
cat << 'EOF' > /etc/bind/db.192
;
; BIND reverse data file for 30.168.192.in-addr.arpa
;
$TTL	604800
@	IN	SOA	lab-smk.xyz. root.lab-smk.xyz. (
			      1		; Serial
			 604800		; Refresh
			  86400		; Retry
			2419200		; Expire
			 604800 )	; Negative Cache TTL
;
@	IN	NS	lab-smk.xyz.
10	IN	PTR	lab-smk.xyz.
10	IN	PTR	www.lab-smk.xyz.
10	IN	PTR	monitor.lab-smk.xyz.
10	IN	PTR	mail.lab-smk.xyz.
EOF

echo "[+] Mengatur /etc/resolv.conf..."
cat << 'EOF' > /etc/resolv.conf
nameserver 192.168.30.10
search lab-smk.xyz
EOF

echo "[+] Merestart bind9..."
systemctl restart bind9

echo "[✔] Selesai! Uji dengan: nslookup lab-smk.xyz dan nslookup 192.168.30.10"
