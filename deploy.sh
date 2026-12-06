#!/bin/bash
set -e

cd /home/soul/projects/xrm2

echo "=== Сборка xrm ==="
mkdir -p build
go build -o build/xrm ./cmd/xrm

if [ "${1:-}" = "--with-agent" ]; then
    echo "=== Сборка и деплой xrm-agent на VPS (192.168.100.1) ==="
    go build -o build/xrm-agent ./cmd/xrm-agent
    scp build/xrm-agent root@192.168.100.1:/tmp/xrm-agent
    ssh root@192.168.100.1 "mv /tmp/xrm-agent /usr/local/bin/xrm-agent && chmod +x /usr/local/bin/xrm-agent && systemctl restart xrm-agent"
fi

echo "=== Обновление бинарника и перезапуск xrm ==="
sudo cp build/xrm /usr/local/bin/xrm.new
sudo chmod +x /usr/local/bin/xrm.new
sudo mv /usr/local/bin/xrm.new /usr/local/bin/xrm
sudo systemctl restart xrm
sleep 2

echo "=== Перезапуск sing-box и sing-box-anytls ==="
sudo systemctl restart sing-box
sudo systemctl restart sing-box-anytls
sleep 2

echo "=== Статус ==="
sudo systemctl status xrm --no-pager | head -3
sudo systemctl status sing-box --no-pager | head -3
sudo systemctl status sing-box-anytls --no-pager | head -3

echo ""
echo "=== Порты ==="
sudo ss -tlnp | grep -E ':(443|2080|8446)' || true
