#!/bin/bash

# Проверка параметров
if [ $# -ne 0 ]; then
    echo "Ошибка: скрипт не должен принимать параметры."
    exit 1
fi

# Функция преобразования CIDR в десятичную маску
cidr_to_mask() {
    local cidr=$1
    local mask=""
    local full_octets=$((cidr / 8))
    local remainder=$((cidr % 8))
    for i in 0 1 2 3; do
        if [ $i -lt $full_octets ]; then
            mask="${mask}255."
        elif [ $i -eq $full_octets ]; then
            if [ $remainder -eq 0 ]; then
                mask="${mask}0."
            else
                local octet=$((256 - 2**(8-remainder)))
                mask="${mask}${octet}."
            fi
        else
            mask="${mask}0."
        fi
    done
    echo "${mask%.}"
}

# HOSTNAME
HOSTNAME=$(hostname)

# TIMEZONE
TIMEZONE=$(timedatectl | grep "Time zone" | awk '{print $3, $4, $5}')

# USER
USER=$(whoami)

# OS
OS=$(lsb_release -d | cut -f2)

# DATE
DATE=$(date +"%d %B %Y %H:%M:%S")

# UPTIME
UPTIME=$(uptime -p | sed 's/up //')

# UPTIME_SEC
UPTIME_SEC=$(cat /proc/uptime | awk '{print int($1)}')

# IP (через маршрут к внешнему адресу)
IP=$(ip -4 route get 1.1.1.1 2>/dev/null | grep -oP 'src\s+\K\S+')
if [ -z "$IP" ]; then
    IP=$(ip -4 addr show | grep -oP '(?<=inet\s)\d+(\.\d+){3}' | grep -v '127.0.0.1' | head -1)
fi

# Интерфейс
INTERFACE=$(ip -4 route get 1.1.1.1 2>/dev/null | grep -oP 'dev\s+\K\S+')
if [ -z "$INTERFACE" ]; then
    INTERFACE=$(ip -4 addr show | grep -B2 "$IP" | head -1 | awk '{print $2}' | tr -d ':' | grep -o '^[^@]*')
fi

# CIDR маска
CIDR=$(ip -4 addr show "$INTERFACE" | grep -oP '(?<=inet\s)\d+(\.\d+){3}/\d+' | cut -d'/' -f2)

# Десятичная маска через функцию
if [ -n "$CIDR" ]; then
    MASK_DEC=$(cidr_to_mask "$CIDR")
else
    MASK_DEC="undefined"
fi

# GATEWAY
GATEWAY=$(ip route | grep default | awk '{print $3}')

# RAM
RAM_TOTAL=$(free -m | awk '/^Mem:/ {printf "%.3f GB", $2/1024}')
RAM_USED=$(free -m | awk '/^Mem:/ {printf "%.3f GB", $3/1024}')
RAM_FREE=$(free -m | awk '/^Mem:/ {printf "%.3f GB", $4/1024}')

# SPACE_ROOT
SPACE_ROOT=$(df -m / | awk 'NR==2 {printf "%.2f MB", $2}')
SPACE_ROOT_USED=$(df -m / | awk 'NR==2 {printf "%.2f MB", $3}')
SPACE_ROOT_FREE=$(df -m / | awk 'NR==2 {printf "%.2f MB", $4}')

# Вывод
echo "HOSTNAME = $HOSTNAME"
echo "TIMEZONE = $TIMEZONE"
echo "USER = $USER"
echo "OS = $OS"
echo "DATE = $DATE"
echo "UPTIME = $UPTIME"
echo "UPTIME_SEC = $UPTIME_SEC"
echo "IP = $IP"
echo "MASK = $MASK_DEC"
echo "GATEWAY = $GATEWAY"
echo "RAM_TOTAL = $RAM_TOTAL"
echo "RAM_USED = $RAM_USED"
echo "RAM_FREE = $RAM_FREE"
echo "SPACE_ROOT = $SPACE_ROOT"
echo "SPACE_ROOT_USED = $SPACE_ROOT_USED"
echo "SPACE_ROOT_FREE = $SPACE_ROOT_FREE"

# Сохранение
echo ""
read -p "Записать данные в файл? (Y/N): " answer
if [[ "$answer" == "Y" || "$answer" == "y" ]]; then
    filename=$(date +"%d_%m_%y_%H_%M_%S").status
    {
        echo "HOSTNAME = $HOSTNAME"
        echo "TIMEZONE = $TIMEZONE"
        echo "USER = $USER"
        echo "OS = $OS"
        echo "DATE = $DATE"
        echo "UPTIME = $UPTIME"
        echo "UPTIME_SEC = $UPTIME_SEC"
        echo "IP = $IP"
        echo "MASK = $MASK_DEC"
        echo "GATEWAY = $GATEWAY"
        echo "RAM_TOTAL = $RAM_TOTAL"
        echo "RAM_USED = $RAM_USED"
        echo "RAM_FREE = $RAM_FREE"
        echo "SPACE_ROOT = $SPACE_ROOT"
        echo "SPACE_ROOT_USED = $SPACE_ROOT_USED"
        echo "SPACE_ROOT_FREE = $SPACE_ROOT_FREE"
    } > "$filename"
    echo "Данные сохранены в файл: $filename"
else
    echo "Сохранение отменено."
fi
