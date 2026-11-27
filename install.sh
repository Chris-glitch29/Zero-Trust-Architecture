#!/bin/sh
set -e

echo "[*] Deploying ZT-NAC firewall hooks..."
mkdir -p /etc/nftables.d /usr/share/nftables.d/chain-pre/forward_lan /www/cgi-bin
cp config/zt_nac.nft /etc/nftables.d/zt_nac.nft
cp config/10-zt-nac.nft /usr/share/nftables.d/chain-pre/forward_lan/10-zt-nac.nft

echo "[*] Deploying CGI portal..."
cp www/cgi-bin/portal /www/cgi-bin/portal
chmod +x /www/cgi-bin/portal
echo '<meta http-equiv="refresh" content="0; url=/cgi-bin/portal">' > /www/index.html

echo "[*] Configuring UCI firewall and uhttpd..."
uci set network.lan.device='eth1'
uci commit network

uci set firewall.@zone[0].forward='REJECT'
uci set firewall.@zone[1].masq='1'
uci add firewall rule
uci set firewall.@rule[-1].name='Allow-Quarantine-DNS'
uci set firewall.@rule[-1].src='lan'
uci set firewall.@rule[-1].dest='wan'
uci set firewall.@rule[-1].proto='tcp udp'
uci set firewall.@rule[-1].dest_port='53'
uci set firewall.@rule[-1].target='ACCEPT'

uci add firewall rule
uci set firewall.@rule[-1].name='Allow-Portal-Port'
uci set firewall.@rule[-1].src='lan'
uci set firewall.@rule[-1].proto='tcp'
uci set firewall.@rule[-1].dest_port='8080'
uci set firewall.@rule[-1].target='ACCEPT'
uci commit firewall

uci set uhttpd.captive=uhttpd
uci delete uhttpd.captive.listen_http 2>/dev/null || true
uci add_list uhttpd.captive.listen_http='0.0.0.0:8080'
uci set uhttpd.captive.home='/www'
uci set uhttpd.captive.cgi_prefix='/cgi-bin'
uci set uhttpd.captive.error_page='/cgi-bin/portal'
uci set uhttpd.captive.index_page='index.html'
uci commit uhttpd

/etc/init.d/uhttpd enable
/etc/init.d/uhttpd restart
/etc/init.d/firewall restart
echo "[+] ZT-NAC Gateway deployed successfully."
