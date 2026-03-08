#!/bin/bash

# Функция преобразования CIDR в маску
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

# Проверка параметров
check_params() {
    if [ $# -ne 4 ]; then
        echo "Ошибка: необходимо 4 параметра (цифры от 1 до 6)."
        exit 1
    fi
    for param in "$@"; do
        if ! [[ "$param" =~ ^[1-6]$ ]]; then
            echo "Ошибка: параметры должны быть числами от 1 до 6."
            exit 1
        fi
    done
    if [ "$1" -eq "$2" ]; then
        echo "Ошибка: цвет фона и текста названий не должны совпадать."
        exit 1
    fi
    if [ "$3" -eq "$4" ]; then
        echo "Ошибка: цвет фона и текста значений не должны совпадать."
        exit 1
    fi
}

check_params "$@"

# Получаем коды цветов
get_bg() {
    case $1 in
        1) echo "\033[47m";;
        2) echo "\033[41m";;
        3) echo "\033[42m";;
        4) echo "\033[44m";;
        5) echo "\033[45m";;
        6) echo "\033[40m";;
    esac
}
get_fg() {
    case $1 in
        1) echo "\033[37m";;
        2) echo "\033[31m";;
        3) echo "\033[32m";;
        4) echo "\033[34m";;
        5) echo "\033[35m";;
        6) echo "\033[30m";;
    esac
}

bg_name_code=$(get_bg $1)
fg_name_code=$(get_fg $2)
bg_value_code=$(get_bg $3)
fg_value_code=$(get_fg $4)
reset="\033[0m"

# Сбор данных системы (очищаем от лишних пробелов)
HOSTNAME=$(hostname | xargs)
TIMEZONE=$(timedatectl | grep "Time zone" | awk '{print $3, $4, $5}' | xargs)
USER=$(whoami | xargs)
OS=$(lsb_release -d | cut -f2 | xargs)
DATE=$(date +"%d %B %Y %H:%M:%S" | xargs)
UPTIME=$(uptime -p | sed 's/up //' | xargs)
UPTIME_SEC=$(cat /proc/uptime | awk '{print int($1)}' | xargs)
IP=$(ip -4 route get 1.1.1.1 2>/dev/null | grep -oP 'src\s+\K\S+')
if [ -z "$IP" ]; then
    IP=$(ip -4 addr show | grep -oP '(?<=inet\s)\d+(\.\d+){3}' | grep -v '127.0.0.1' | head -1 | xargs)
fi
INTERFACE=$(ip -4 route get 1.1.1.1 2>/dev/null | grep -oP 'dev\s+\K\S+')
if [ -z "$INTERFACE" ]; then
    INTERFACE=$(ip -4 addr show | grep -B2 "$IP" | head -1 | awk '{print $2}' | tr -d ':' | grep -o '^[^@]*' | xargs)
fi
CIDR=$(ip -4 addr show "$INTERFACE" | grep -oP '(?<=inet\s)\d+(\.\d+){3}/\d+' | cut -d'/' -f2)
if [ -n "$CIDR" ]; then
    MASK_DEC=$(cidr_to_mask "$CIDR" | xargs)
else
    MASK_DEC="undefined"
fi
GATEWAY=$(ip route | grep default | awk '{print $3}' | xargs)
RAM_TOTAL=$(free -m | awk '/^Mem:/ {printf "%.3f GB", $2/1024}' | xargs)
RAM_USED=$(free -m | awk '/^Mem:/ {printf "%.3f GB", $3/1024}' | xargs)
RAM_FREE=$(free -m | awk '/^Mem:/ {printf "%.3f GB", $4/1024}' | xargs)
SPACE_ROOT=$(df -m / | awk 'NR==2 {printf "%.2f MB", $2}' | xargs)
SPACE_ROOT_USED=$(df -m / | awk 'NR==2 {printf "%.2f MB", $3}' | xargs)
SPACE_ROOT_FREE=$(df -m / | awk 'NR==2 {printf "%.2f MB", $4}' | xargs)

# Вывод с цветом через printf
printf "${bg_name_code}${fg_name_code}HOSTNAME${reset} = ${bg_value_code}${fg_value_code}%s${reset}\n" "$HOSTNAME"
printf "${bg_name_code}${fg_name_code}TIMEZONE${reset} = ${bg_value_code}${fg_value_code}%s${reset}\n" "$TIMEZONE"
printf "${bg_name_code}${fg_name_code}USER${reset} = ${bg_value_code}${fg_value_code}%s${reset}\n" "$USER"
printf "${bg_name_code}${fg_name_code}OS${reset} = ${bg_value_code}${fg_value_code}%s${reset}\n" "$OS"
printf "${bg_name_code}${fg_name_code}DATE${reset} = ${bg_value_code}${fg_value_code}%s${reset}\n" "$DATE"
printf "${bg_name_code}${fg_name_code}UPTIME${reset} = ${bg_value_code}${fg_value_code}%s${reset}\n" "$UPTIME"
printf "${bg_name_code}${fg_name_code}UPTIME_SEC${reset} = ${bg_value_code}${fg_value_code}%s${reset}\n" "$UPTIME_SEC"
printf "${bg_name_code}${fg_name_code}IP${reset} = ${bg_value_code}${fg_value_code}%s${reset}\n" "$IP"
printf "${bg_name_code}${fg_name_code}MASK${reset} = ${bg_value_code}${fg_value_code}%s${reset}\n" "$MASK_DEC"
printf "${bg_name_code}${fg_name_code}GATEWAY${reset} = ${bg_value_code}${fg_value_code}%s${reset}\n" "$GATEWAY"
printf "${bg_name_code}${fg_name_code}RAM_TOTAL${reset} = ${bg_value_code}${fg_value_code}%s${reset}\n" "$RAM_TOTAL"
printf "${bg_name_code}${fg_name_code}RAM_USED${reset} = ${bg_value_code}${fg_value_code}%s${reset}\n" "$RAM_USED"
printf "${bg_name_code}${fg_name_code}RAM_FREE${reset} = ${bg_value_code}${fg_value_code}%s${reset}\n" "$RAM_FREE"
printf "${bg_name_code}${fg_name_code}SPACE_ROOT${reset} = ${bg_value_code}${fg_value_code}%s${reset}\n" "$SPACE_ROOT"
printf "${bg_name_code}${fg_name_code}SPACE_ROOT_USED${reset} = ${bg_value_code}${fg_value_code}%s${reset}\n" "$SPACE_ROOT_USED"
printf "${bg_name_code}${fg_name_code}SPACE_ROOT_FREE${reset} = ${bg_value_code}${fg_value_code}%s${reset}\n" "$SPACE_ROOT_FREE"
