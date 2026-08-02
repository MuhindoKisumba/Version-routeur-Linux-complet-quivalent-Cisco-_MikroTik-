
# ROUTEUR LINUX COMPLET (ÉQUIVALENT CISCO / MIKROTIK)
# OS : Ubuntu Server / Debian
############################################################


# 1 PRÉREQUIS
############################

sudo apt update -y
sudo apt install -y iproute2 iptables iptables-persistent vlan dnsmasq net-tools


# 2 ACTIVER LE ROUTAGE IP
############################

echo "net.ipv4.ip_forward=1" | sudo tee /etc/sysctl.d/99-router.conf
sudo sysctl --system


# 3 INTERFACES
############################
# eth0 = WAN (Internet)
# eth1 = LAN (Trunk VLAN)

sudo ip link set eth0 up
sudo ip link set eth1 up


# 4 CONFIGURATION VLAN
############################

sudo modprobe 8021q

# VLAN 10 - ADMIN
sudo ip link add link eth1 name eth1.10 type vlan id 10
sudo ip addr add 192.168.10.1/24 dev eth1.10
sudo ip link set eth1.10 up

# VLAN 20 - STAFF
sudo ip link add link eth1 name eth1.20 type vlan id 20
sudo ip addr add 192.168.20.1/24 dev eth1.20
sudo ip link set eth1.20 up

# VLAN 30 - INVITES
sudo ip link add link eth1 name eth1.30 type vlan id 30
sudo ip addr add 192.168.30.1/24 dev eth1.30
sudo ip link set eth1.30 up


# 5 ROUTES
############################

sudo ip route add default via 192.168.1.1 dev eth0


# 6 NAT (MASQUERADE)
############################

sudo iptables -t nat -A POSTROUTING -o eth0 -j MASQUERADE


# 7 FIREWALL (IPTABLES)
############################

# Nettoyage
sudo iptables -F
sudo iptables -t nat -F
sudo iptables -X

# Politiques
sudo iptables -P INPUT DROP
sudo iptables -P FORWARD DROP
sudo iptables -P OUTPUT ACCEPT

# Loopback
sudo iptables -A INPUT -i lo -j ACCEPT

# Connexions établies
sudo iptables -A INPUT -m state --state ESTABLISHED,RELATED -j ACCEPT
sudo iptables -A FORWARD -m state --state ESTABLISHED,RELATED -j ACCEPT

# SSH (Admin uniquement)
sudo iptables -A INPUT -p tcp --dport 22 -s 192.168.10.0/24 -j ACCEPT

# ICMP
sudo iptables -A INPUT -p icmp -j ACCEPT

# Autoriser LAN vers Internet
sudo iptables -A FORWARD -i eth1.10 -o eth0 -j ACCEPT
sudo iptables -A FORWARD -i eth1.20 -o eth0 -j ACCEPT
sudo iptables -A FORWARD -i eth1.30 -o eth0 -j ACCEPT

# Interdire VLAN INVITES vers ADMIN
sudo iptables -A FORWARD -s 192.168.30.0/24 -d 192.168.10.0/24 -j DROP


# 8 DHCP + DNS (DNSMASQ)
############################

sudo tee /etc/dnsmasq.conf <<EOF
interface=eth1.10
interface=eth1.20
interface=eth1.30

dhcp-range=eth1.10,192.168.10.50,192.168.10.100,12h
dhcp-range=eth1.20,192.168.20.50,192.168.20.150,12h
dhcp-range=eth1.30,192.168.30.50,192.168.30.200,6h

dhcp-option=option:router,192.168.10.1
dhcp-option=option:dns-server,8.8.8.8,1.1.1.1
EOF

sudo systemctl restart dnsmasq
sudo systemctl enable dnsmasq


# 9 SAUVEGARDE FIREWALL
############################

sudo netfilter-persistent save
sudo netfilter-persistent reload


# 10 TESTS
############################

ip addr
ip route
iptables -L -v
ping 8.8.8.8
ping google.com


# FIN – ROUTEUR LINUX OPÉRATIONNEL
##################################
