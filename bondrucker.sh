#!/bin/bash
# Meine Kasse – Bondrucker (z. B. PT-210) dauerhaft als /dev/rfcomm0 einrichten,
# damit er auch nach einem Neustart automatisch verfügbar ist.
# Aufruf:  wget -qO- https://wrastil82-arch.github.io/Kasse/bondrucker.sh | sudo bash -s AA:BB:CC:DD:EE:FF
# Entfernen: sudo systemctl disable --now kasse-bondrucker; sudo rm /etc/systemd/system/kasse-bondrucker.service
set -e
MAC="$1"
if [ "$(id -u)" != 0 ]; then echo "Bitte mit sudo ausführen."; exit 1; fi
if ! [[ "$MAC" =~ ^([0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2}$ ]]; then
  echo "Bitte die Bluetooth-Adresse des Druckers angeben, z. B.:"
  echo "  wget -qO- https://wrastil82-arch.github.io/Kasse/bondrucker.sh | sudo bash -s 86:67:7A:12:34:56"
  exit 1
fi
RF="$(command -v rfcomm || true)"
if [ -z "$RF" ]; then echo "Das Programm 'rfcomm' fehlt. Bitte zuerst: sudo apt install bluez"; exit 1; fi

# Jeder darf auf /dev/rfcomm* zugreifen (für Chrome)
echo 'KERNEL=="rfcomm[0-9]*", MODE="0666"' > /etc/udev/rules.d/71-kasse-bondrucker.rules
udevadm control --reload-rules

cat > /etc/systemd/system/kasse-bondrucker.service <<EOF
[Unit]
Description=Bondrucker fuer Meine Kasse (rfcomm0 -> $MAC)
After=bluetooth.service
Wants=bluetooth.service

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStartPre=-$RF release 0
ExecStart=$RF bind 0 $MAC
ExecStartPost=/bin/sleep 1
ExecStartPost=-/bin/chmod 666 /dev/rfcomm0
ExecStop=$RF release 0

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable kasse-bondrucker.service >/dev/null 2>&1
systemctl restart kasse-bondrucker.service
echo
"$RF" || true
echo
echo "✅ Fertig. Der Bondrucker ist jetzt als rfcomm0 eingerichtet – auch nach jedem Neustart."
echo "   In der Kasse ggf. einmal „Bondrucker verbinden“ → rfcomm0 wählen."
