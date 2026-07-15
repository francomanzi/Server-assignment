#!/bin/bash

set -euo pipefail
 
LB_IP="172.20.0.10"
ROLE="${1:-}"
 
if [[ "$ROLE" != "web" && "$ROLE" != "lb" ]]; then
  echo "Usage: sudo $0 [web|lb]"
  echo "  web  - use on web-01 / web-02 (restrict port 80 to lb-01 only)"
  echo "  lb   - use on lb-01 (open 22, 80, 443 to anywhere)"
  exit 1
fi
 
if [[ $EUID -ne 0 ]]; then
  echo "This script must be run as root (use sudo)."
  exit 1
fi
 
echo ">>> Flushing existing INPUT rules..."
iptables -F INPUT
 
echo ">>> Allowing loopback traffic..."
iptables -A INPUT -i lo -j ACCEPT
 
echo ">>> Allowing SSH (22) from anywhere..."
iptables -A INPUT -p tcp --dport 22 -j ACCEPT
 
if [[ "$ROLE" == "web" ]]; then
  echo ">>> Allowing HTTP (80) ONLY from load balancer ($LB_IP)..."
  iptables -A INPUT -p tcp --dport 80 -s "$LB_IP" -j ACCEPT
elif [[ "$ROLE" == "lb" ]]; then
  echo ">>> Allowing HTTPS (443) from anywhere..."
  iptables -A INPUT -p tcp --dport 443 -j ACCEPT
  echo ">>> Allowing HTTP (80) from anywhere (for HTTP->HTTPS redirect)..."
  iptables -A INPUT -p tcp --dport 80 -j ACCEPT
fi
 
echo ">>> Allowing established/related connections..."
iptables -A INPUT -m state --state ESTABLISHED,RELATED -j ACCEPT
 
echo ">>> Dropping everything else..."
iptables -A INPUT -j DROP
 
echo ""
echo ">>> Done. Current INPUT chain:"
iptables -L INPUT -v -n
 
