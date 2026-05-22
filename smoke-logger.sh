#!/bin/bash

# Путь к файлу в директории самого скрипта
SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
LOG_FILE="$SCRIPT_DIR/smoking_log.txt"

# Выбор языка при старте
clear
echo "==================================="
echo "  Select Language / Выберите язык  "
echo "==================================="
echo "1) English"
echo "2) Русский"
echo "-----------------------------------"
read -p "Choice / Выбор [1-2]: " lang_choice

if [ "$lang_choice" -eq 1 ]; then
    LANG="EN"
else
    LANG="RU"
fi
clear

# Функция для вывода текста на нужном языке
msg() {
    local key=$1
    case $key in
        # Меню
        title)       [ "$LANG" == "RU" ] && echo "   SMOKE TRACKER (Снижение дозы)  " || echo "   SMOKE TRACKER (Harm Reduction) " ;;
        opt1)        [ "$LANG" == "RU" ] && echo "1) Добавить выкуренную сигарету" || echo "1) Log a smoked cigarette" ;;
        opt2)        [ "$LANG" == "RU" ] && echo "2) Чекнуть статистику и промежутки за сегодня" || echo "2) Check today's stats and intervals" ;;
        opt3)        [ "$LANG" == "RU" ] && echo "3) Выйти из программы" || echo "3) Exit program" ;;
        prompt)      [ "$LANG" == "RU" ] && echo "Выберите действие [1-3]: " || echo "Choose action [1-3]: " ;;
        invalid)     [ "$LANG" == "RU" ] && echo "[-] Неверный пункт меню, попробуй еще раз." || echo "[-] Invalid option, try again." ;;
        press_enter) [ "$LANG" == "RU" ] && echo "Нажми Enter, чтобы вернуть меню..." || echo "Press Enter to return to menu..." ;;
        bye)         [ "$LANG" == "RU" ] && echo "Держись, бросить курить — это реально. Пока!" || echo "Stay strong, quitting is real. Bye!" ;;
        
        # Статистика общего плана
        header)      [ "$LANG" == "RU" ] && echo "=== СТАТИСТИКА ЗА СЕГОДНЯ ===" || echo "=== TODAY'S STATISTICS ===" ;;
        total)       [ "$LANG" == "RU" ] && echo "Всего выкурено" || echo "Total smoked" ;;
        zero_smoke)  [ "$LANG" == "RU" ] && echo "Вы еще не курили сегодня. Так держать!" || echo "You haven't smoked today. Keep it up!" ;;
        added)       [ "$LANG" == "RU" ] && echo "[+] Запись добавлена" || echo "[+] Record added" ;;
        already)     [ "$LANG" == "RU" ] && echo "Это уже %s-я за сегодня." || echo "This is already number %s today." ;;
        
        # Расчеты времени
        after_prev)  [ "$LANG" == "RU" ] && echo "через %s мин после предыдущей" || echo "%s min after previous" ;;
        avg_need)    [ "$LANG" == "RU" ] && echo "Средний перерыв: нужен хотя бы второй покур за день." || echo "Average interval: need at least a second smoke today." ;;
        avg_interval)[ "$LANG" == "RU" ] && echo "Средний перерыв между покурами: %s мин." || echo "Average break between smokes: %s min." ;;
        since_last)  [ "$LANG" == "RU" ] && echo "Прошло с последнего покура" || echo "Time since last smoke" ;;
        hour_short)  [ "$LANG" == "RU" ] && echo "ч." || echo "h." ;;
        min_short)   [ "$LANG" == "RU" ] && echo "мин." || echo "m." ;;
    esac
}

show_stats() {
    TODAY=$(date '+%Y-%m-%d')
    
    if [ ! -f "$LOG_FILE" ]; then
        msg header
        printf "$(msg total): 0\n"
        echo "-----------------------------------"
        msg zero_smoke
        return
    fi

    LINES=$(grep "$TODAY" "$LOG_FILE" | awk '{print $2}')
    TOTAL_TODAY=$(echo "$LINES" | wc -w)

    msg header
    printf "$(msg total): %s\n" "$TOTAL_TODAY"
    echo "-----------------------------------"

    if [ "$TOTAL_TODAY" -eq 0 ]; then
        msg zero_smoke
        return
    fi

    local prev_sec=0
    local count=0
    local total_diff_sec=0
    local last_time=""

    while read -r current_time; do
        if [ -z "$current_time" ]; then continue; fi
        
        current_sec=$(date -d "$current_time" +%s)
        last_time="$current_time"
        
        if [ "$prev_sec" -eq 0 ]; then
            echo "1. $current_time"
        else
            diff_sec=$((current_sec - prev_sec))
            diff_min=$((diff_sec / 60))
            total_diff_sec=$((total_diff_sec + diff_sec))
            count=$((count + 1))
            
            local comment=$(printf "$(msg after_prev)" "$diff_min")
            echo "$((count + 1)). $current_time ($comment)"
        fi
        prev_sec=$current_sec
    done <<< "$LINES"

    echo "-----------------------------------"
    
    # 1. Среднее время
    if [ "$count" -gt 0 ]; then
        avg_sec=$((total_diff_sec / count))
        avg_min=$((avg_sec / 60))
        printf "$(msg avg_interval)\n" "$avg_min"
    else
        msg avg_need
    fi

    # 2. Прошло с последнего
    NOW_SEC=$(date +%s)
    LAST_SEC=$(date -d "$last_time" +%s)
    SINCE_LAST_SEC=$((NOW_SEC - LAST_SEC))
    SINCE_LAST_MIN=$((SINCE_LAST_SEC / 60))
    
    if [ "$SINCE_LAST_MIN" -ge 60 ]; then
        H=$((SINCE_LAST_MIN / 60))
        M=$((SINCE_LAST_MIN % 60))
        printf "$(msg since_last): %s %s %s %s\n" "$H" "$(msg hour_short)" "$M" "$(msg min_short)"
    else
        printf "$(msg since_last): %s %s\n" "$SINCE_LAST_MIN" "$(msg min_short)"
    fi
}

# Бесконечный цикл программы
while true; do
    echo "==================================="
    msg title
    echo "==================================="
    msg opt1
    msg opt2
    msg opt3
    echo "-----------------------------------"
    read -p "$(msg prompt)" choice

    case $choice in
        1)
            NOW=$(date '+%Y-%m-%d %H:%M:%S')
            echo "$NOW" >> "$LOG_FILE"
            echo ""
            msg added
            echo ": $NOW"
            
            TODAY=$(date '+%Y-%m-%d')
            TOTAL=$(grep -c "$TODAY" "$LOG_FILE")
            printf "$(msg already)\n" "$TOTAL"
            ;;
        2)
            show_stats
            ;;
        3)
            echo ""
            msg bye
            exit 0
            ;;
        *)
            echo ""
            msg invalid
            ;;
    esac
    
    echo ""
    msg press_enter
    read
    clear
done
