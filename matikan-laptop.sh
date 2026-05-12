#!/bin/bash

# --- 1. KONFIGURASI USER (WAJIB DIISI) ---
MY_USER=$(whoami)
MY_HOME="/home/$MY_USER"
LOG_FILE="/tmp/hibernate_monitor.log"

# --- 2. SETUP ENVIRONMENT ---
export DISPLAY=:0
# Mencari file Xauthority yang sedang aktif secara otomatis
export XAUTHORITY=$(find /run/user/$(id -u $MY_USER) -name "Xauthority" | head -n 1)
[ -z "$XAUTHORITY" ] && export XAUTHORITY="$MY_HOME/.Xauthority"

# Agar aplikasi GUI bisa bicara dengan desktop manager
export DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$(id -u $MY_USER)/bus"

log_msg() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') [$1] - $2" >> "$LOG_FILE"
}

log_msg "INFO" "=== Pengecekan dimulai ==="

# --- 3. AMBIL DATA BATERAI ---
if [ -f /sys/class/power_supply/BAT0/capacity ]; then
    persen=$(cat /sys/class/power_supply/BAT0/capacity)
    status=$(cat /sys/class/power_supply/BAT0/status)
    log_msg "INFO" "Baterai: $persen%, Status: $status"
else
    log_msg "ERROR" "File baterai tidak ditemukan!"
    exit 1
fi

# --- 4. LOGIKA UTAMA ---
# --- 4. LOGIKA UTAMA ---

# KONDISI 1: KRITIS (Langsung Hibernate tanpa tanya)
if [ "$persen" -le 30 ] && [ "$status" = "Discharging" ]; then
    log_msg "CRITICAL" "Baterai kritis ($persen%). Memaksa hibernate sekarang!"
    /usr/bin/notify-send -u critical "SISTEM" "Baterai kritis! Memaksa hibernasi..."
    /usr/bin/systemctl hibernate >> "$LOG_FILE" 2>&1

# KONDISI 2: PERINGATAN (Sesuai setting Anda sebelumnya di 80%)
elif [ "$persen" -eq 80 ] && [ "$status" = "Discharging" ]; then
    
    # Cek status layar (X11)
    screen_off=$(/usr/bin/xset q 2>/dev/null | grep -i "Monitor is Off")
    
    if [ -n "$screen_off" ]; then
        log_msg "INFO" "Layar MATI. Langsung eksekusi hibernate."
        /usr/bin/systemctl hibernate >> "$LOG_FILE" 2>&1
    else
        log_msg "INFO" "Layar NYALA. Memanggil dialog YAD..."
        
        # Panggil YAD (Gunakan path dinamis agar menghindari error 127)
        YAD_CMD=$(command -v yad)
        if [ -z "$YAD_CMD" ]; then
            log_msg "ERROR" "YAD tidak ditemukan, install dulu ya. Gagal memunculkan dialog."
            exit 127
        fi

        $YAD_CMD --question \
            --title="Peringatan Daya" \
            --text="Baterai sudah $persen%.\nHibernate sekarang?" \
            --button="Ya! Hibernate:0" \
            --button="Tidak! Biarkan:1" \
            --timeout=30 \
            --always-on-top \
            --center \
            --width=300

        YAD_EXIT=$?

        if [ $YAD_EXIT -eq 0 ]; then
            log_msg "INFO" "User memilih YA. Menjalankan hibernate."
            /usr/bin/systemctl hibernate >> "$LOG_FILE" 2>&1
        elif [ $YAD_EXIT -eq 1 ]; then
            log_msg "INFO" "User memilih TIDAK. Dibatalkan."
        fi
    fi
else
    log_msg "INFO" "Kondisi tidak terpenuhi (Baterai di atas 80% atau sedang charge)."
fi

log_msg "INFO" "=== Selesai ==="