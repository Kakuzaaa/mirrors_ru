#!/bin/bash

set -e

# Список зеркал (можешь расширять)
MIRRORS=(
    "http://mirror.yandex.ru/ubuntu/"
    "http://ru.archive.ubuntu.com/ubuntu/"
    "http://mirror.truenetwork.ru/ubuntu/"
    "http://mirror.docker.ru/ubuntu/"
    "http://mirror.hetzner.com/ubuntu/"
)

DIST=$(lsb_release -cs)
TEST_PATH="dists/$DIST/Release"

echo "== Проверка зеркал для $DIST =="

BEST_MIRROR=""
BEST_TIME=999999

for MIRROR in "${MIRRORS[@]}"; do
    URL="${MIRROR}${TEST_PATH}"

    echo -n "Проверка $MIRROR ... "

    TIME=$(curl -o /dev/null -s -w "%{time_total}" --max-time 5 "$URL" || echo "999")

    # Проверяем, что файл вообще доступен
    HTTP_CODE=$(curl -o /dev/null -s -w "%{http_code}" --max-time 5 "$URL")

    if [[ "$HTTP_CODE" == "200" ]]; then
        echo "OK (${TIME}s)"

        # сравнение времени
        IS_BETTER=$(echo "$TIME < $BEST_TIME" | bc)

        if [[ "$IS_BETTER" -eq 1 ]]; then
            BEST_TIME=$TIME
            BEST_MIRROR=$MIRROR
        fi
    else
        echo "FAIL (HTTP $HTTP_CODE)"
    fi
done

if [[ -z "$BEST_MIRROR" ]]; then
    echo "❌ Не удалось найти рабочее зеркало"
    exit 1
fi

echo "== Лучшее зеркало: $BEST_MIRROR (${BEST_TIME}s) =="

# Бэкап
sudo cp /etc/apt/sources.list /etc/apt/sources.list.backup

# Замена зеркал
sudo sed -i "s|http://.*ubuntu.com/ubuntu/|$BEST_MIRROR|g" /etc/apt/sources.list

echo "== Обновление пакетов =="
sudo apt update

echo "✅ Готово"
