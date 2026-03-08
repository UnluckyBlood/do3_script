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

# Цвета по умолчанию
DEFAULT_BG_NAME=6   # чёрный фон для названий
DEFAULT_FG_NAME=1   # белый текст для названий
DEFAULT_BG_VALUE=2  # красный фон для значений
DEFAULT_FG_VALUE=4  # синий текст для значений

# Функция загрузки конфигурации
load_config() {
    local config_file="./config.conf"
    if [ -f "$config_file" ]; then
        while IFS='=' read -r key value; do
            key=$(echo "$key" | xargs)
            value=$(echo "$value" | xargs)
            if [[ -n "$key" && -n "$value" && "$value" =~ ^[1-6]$ ]]; then
                case "$key" in
                    column1_background) BG_NAME="$value" ;;
                    column1_font_color) FG_NAME="$value" ;;
                    column2_background) BG_VALUE="$value" ;;
                    column2_font_color) FG_VALUE="$value" ;;
                esac
            fi
        done < "$config_file"
    fi
}

# Инициализация переменных значениями по умолчанию
BG_NAME="$DEFAULT_BG_NAME"
FG_NAME="$DEFAULT_FG_NAME"
BG_VALUE="$DEFAULT_BG_VALUE"
FG_VALUE="$DEFAULT_FG_VALUE"

# Загружаем конфиг (если есть)
load_config

# Проверка на совпадение цветов внутри каждой колонки
if [ "$BG_NAME" -eq "$FG_NAME" ]; then
    echo "Ошибка: цвет фона и текста названий совпадают. Исправьте конфигурацию."
    exit 1
fi
if [ "$BG_VALUE" -eq "$FG_VALUE" ]; then
    echo "Ошибка: цвет фона и текста значений совпадают. Исправьте конфигурацию."
    exit 1
fi

# Получаем ANSI-коды цветов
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

bg_name_code=$(get_bg $BG_NAME)
fg_name_code=$(get_fg $FG_NAME)
bg_value_code=$(get_bg $BG_VALUE)
fg_value_code=$(get_fg $FG_VALUE)
reset="\033[0m"

# Функция для получения названия цвета по номеру
color_name() {
    case $1 in
        1) echo "white" ;;
        2) echo "red" ;;
        3) echo "green" ;;
        4) echo "blue" ;;
        5) echo "purple" ;;
        6) echo "black" ;;
    esac
}

# Сбор данных системы (с очисткой от лишних пробелов)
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

# Вывод цветовой схемы
echo ""
echo "Column 1 background = $([ "$BG_NAME" == "$DEFAULT_BG_NAME" ] && echo "default" || echo "$BG_NAME") ($(color_name $BG_NAME))"
echo "Column 1 font color = $([ "$FG_NAME" == "$DEFAULT_FG_NAME" ] && echo "default" || echo "$FG_NAME") ($(color_name $FG_NAME))"
echo "Column 2 background = $([ "$BG_VALUE" == "$DEFAULT_BG_VALUE" ] && echo "default" || echo "$BG_VALUE") ($(color_name $BG_VALUE))"
echo "Column 2 font color = $([ "$FG_VALUE" == "$DEFAULT_FG_VALUE" ] && echo "default" || echo "$FG_VALUE") ($(color_name $FG_VALUE))"
