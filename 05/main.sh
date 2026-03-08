#!/bin/bash

# Устанавливаем локаль для чисел с точкой (чтобы не было запятых в размерах и времени)
export LC_NUMERIC=C

# Проверка количества параметров
if [ $# -ne 1 ]; then
    echo "Ошибка: необходимо указать один параметр (путь к директории, оканчивающийся на /)"
    exit 1
fi

# Проверка, что параметр оканчивается на /
if [[ "$1" != */ ]]; then
    echo "Ошибка: путь должен оканчиваться на '/'"
    exit 1
fi

# Проверка, что директория существует
if [ ! -d "$1" ]; then
    echo "Ошибка: директория '$1' не существует"
    exit 1
fi

# Запоминаем время старта (используем секунды с наносекундами, но в C-locale)
start_time=$(date +%s.%N)

# 1. Общее количество папок (включая вложенные)
total_folders=$(find "$1" -type d 2>/dev/null | wc -l)
echo "Total number of folders (including all nested ones) = $total_folders"

# 2. Топ 5 папок с максимальным размером
echo "TOP 5 folders of maximum size arranged in descending order (path and size):"
# Используем du, сортируем по размеру, берём первые 5, выводим с номером
du -h "$1"* 2>/dev/null | sort -hr | head -5 | awk '{printf "%d - %s, %s\n", NR, $2, $1}'

# 3. Общее количество файлов
total_files=$(find "$1" -type f 2>/dev/null | wc -l)
echo "Total number of files = $total_files"

# 4. Количество файлов по типам
conf_files=$(find "$1" -type f -name "*.conf" 2>/dev/null | wc -l)
text_files=$(find "$1" -type f -name "*.txt" 2>/dev/null | wc -l)
exec_files=$(find "$1" -type f -executable 2>/dev/null | wc -l)
log_files=$(find "$1" -type f -name "*.log" 2>/dev/null | wc -l)
archive_files=$(find "$1" -type f \( -name "*.tar" -o -name "*.gz" -o -name "*.zip" -o -name "*.7z" \) 2>/dev/null | wc -l)
symlink_files=$(find "$1" -type l 2>/dev/null | wc -l)

echo "Number of:"
echo "Configuration files (with the .conf extension) = $conf_files"
echo "Text files = $text_files"
echo "Executable files = $exec_files"
echo "Log files (with the extension .log) = $log_files"
echo "Archive files = $archive_files"
echo "Symbolic links = $symlink_files"

# 5. Топ 10 самых больших файлов
echo "TOP 10 files of maximum size arranged in descending order (path, size and type):"
i=0
find "$1" -type f -exec du -h {} + 2>/dev/null | sort -hr | head -10 | while read size path; do
    # Определяем тип по расширению
    ext="${path##*.}"
    case "$ext" in
        conf) type="conf" ;;
        txt) type="txt" ;;
        log) type="log" ;;
        sh|bash) type="exe" ;;
        exe|bin) type="exe" ;;
        tar|gz|zip|7z) type="archive" ;;
        *) type="file" ;;
    esac
    i=$((i+1))
    printf "%d - %s, %s, %s\n" "$i" "$path" "$size" "$type"
done

# 6. Топ 10 самых больших исполняемых файлов с MD5
echo "TOP 10 executable files of the maximum size arranged in descending order (path, size and MD5 hash of file):"
j=0
find "$1" -type f -executable -exec du -h {} + 2>/dev/null | sort -hr | head -10 | while read size path; do
    md5=$(md5sum "$path" 2>/dev/null | awk '{print $1}')
    j=$((j+1))
    printf "%d - %s, %s, %s\n" "$j" "$path" "$size" "$md5"
done

# 7. Время выполнения
end_time=$(date +%s.%N)
# Используем bc, но чтобы избежать проблем с запятой, передаём переменные в C-locale
execution_time=$(echo "$end_time - $start_time" | bc)
printf "Script execution time (in seconds) = %.1f\n" "$execution_time"
