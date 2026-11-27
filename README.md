# Zero Trust Architecture — OpenWrt ZT-NAC Gateway

A lightweight, stateful Zero Trust Network Access (ZT-NAC) captive portal built on OpenWrt (`fw4` / `nftables` + `uhttpd` CGI). Unauthenticated LAN clients are quarantined by default, transparently intercepted on HTTP, and granted time-bound WAN access only after binding their **IPv4 + Hardware MAC tuple** (`ipv4_addr . ether_addr`).

## Architecture
text
[Ubuntu Client: 192.168.1.50 | MAC: 1a:69:8d:d2:5b:a5]
|
(LAN: eth1)
v
+--------------------------------------------------------+
|                 OpenWrt ZT-NAC Gateway                 |
|                                                        |
|  1. DNAT (Port 80 -> 8080) if (IP . MAC) != zt_trusted |
|  2. uhttpd CGI Portal (/www/cgi-bin/portal)            |
|     |- Resolves MAC via ip neigh                     |
|     |- Validates token & logs to /var/log/zt_nac.log   |
|     `- Injects (IP . MAC) into fw4 set (1h timeout)    |
|  3. forward_lan Hook: Accept if (IP . MAC) in set      |
+------------------------+-------------------------------+
| (NAT Masquerade)
(WAN: eth0)
v
[ Internet ]
## Security Controls
* **Default-Deny Quarantine:** LAN-to-WAN forwarding defaults to `REJECT`; only DNS (`53`) and the captive portal (`8080`) are reachable prior to authentication.
* **Layer 2 + Layer 3 Anti-Spoofing:** Uses an `nftables` concatenated set (`type ipv4_addr . ether_addr`) so spoofing an authenticated IPv4 address from a different MAC fails packet validation.
* **Time-Bound Least Privilege:** Sessions automatically expire after `1h` via kernel-enforced `nftables` element timeouts.
* **Audit Logging:** Records all `GRANTED` and `DENIED` attempts with timestamps, IPs, and MAC addresses in `/var/log/zt_nac.log`.

## Production Hardening Roadmap (HTTPS / TLS Layer)
This lab intentionally triggers interception over HTTP (`port 8080`) to prevent browser certificate warnings during captive portal redirection. For production deployments:
1. Install `uhttpd-mod-tls` and `px5g-mbedtls` to terminate TLS on `0.0.0.0:8443`.
2. Deploy an internal PKI certificate (or Let's Encrypt certificate via DNS-01 challenge) and advertise the HTTPS portal URI natively via **RFC 8910 (DHCP Captive-Portal Option 114)**.

## Screenshots

### Portal Access Confirmation
![Portal Access](screenshots/acess.png)

### Mapped IP + MAC Tuple & Session Log
![Mapped IP and Log](screenshots/log.png)

## Screenshots

### Portal Access Confirmation
![Portal Access](screenshots/Access.png)

### Mapped IP + MAC Tuple & Session Log
![Mapped IP and Log](screenshots/Logs.png)
