#!/bin/bash
# Copyright 2009-2026 Joseph Brendler
# SPDX-License-Identifier: GPL-3.0-or-later
#
# router_shake_the_blanket.sh - restart all critical router services

source /usr/sbin/script_header_joetoo

#-----[ variables ]-----------------------------------------------------------------

PN=${0##*/}   # like =$(basename $0) but w/o subshell and function call

key_router_services=(
  dbus
  net.eth0
  net.br0
  ipset
  ulogd
  shorewall
  shorewall6
  dnsmasq
  radvd
  stubby
  hostapd
  haveged
  conntrackd
  openvpn.server
  node_exporter
  prometheus
  systat
  grafana
  alloy
  loki
  rsync
  samba
  cronie
  chronyd
)

#-----[ functions ]-----------------------------------------------------------------

shake-the-blanket() {
for x in "${key_router_services[@]}"; do
  /etc/init.d/$x restart;
done
}

#-----[ main script ]---------------------------------------------------------------
checkroot
separator "$(hostname)" "$PN"
shake-the-blanket

rc-status

j_msg -${notice} -p "${BGon}Done${Boff}"
