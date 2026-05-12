
# laptop battery health assistant manager

This bash script maintains laptop battery health. The script monitors the laptop's battery and makes decisions. When the battery reaches 80%, the script will offer to hibernate, a condition that protects the battery when stored for extended periods of time without use.

Secondly, the script will force the laptop to hibernate if the battery drops below 30%. 

How to setup:
1. sudo apt update && sudo apt install yad
2. mkdir -p ~/.config/systemd/user
3. cp cek-baterai.timer ~/.config/systemd/user/
4. cp battery-check.service ~/.config/systemd/user/
5. systemctl --user daemon-reload
6. systemctl --user enable --now cek-baterai.timer
