#!/bin/sh
set -eu

fail() {
    printf '%s\n' "$1" >&2
    exit 1
}

valid_name() {
    case "$1" in
        ''|[![:alnum:]]*|*[![:alnum:]_.-]*|main|master|HEAD) return 1 ;;
    esac
    git check-ref-format "refs/heads/$1"
}

folders="original analysis evidence reconstructed docs"

workspace_exists() {
    valid_name "$1" || return 1
    for part in . $folders; do
        [ -d "_reference/$1/$part" ] && [ ! -L "_reference/$1/$part" ] || return 1
    done
    [ ! -L "_reference/$1" ] && [ ! -L "_reference/$1/docs/STATUS.md" ] &&
        [ -f "_reference/$1/docs/STATUS.md" ]
}

cd "$(git rev-parse --show-toplevel)" || exit 1
[ ! -L _reference ] || fail "_reference должна быть обычной папкой."
[ "$#" -le 1 ] || fail "Использование: git app [имя | --list]"
current=$(git branch --show-current)

if [ "$#" -eq 0 ]; then
    workspace_exists "$current" || fail "Приложение не выбрано или папка неполна. Список: git app --list. Выбор: git app имя."
    printf '_reference/%s\n' "$current"
    exit 0
fi

if [ "$1" = --list ]; then
    for dir in _reference/*; do
        name=${dir#_reference/}
        if workspace_exists "$name"; then
            if [ "$name" = "$current" ]; then printf '* %s\n' "$name"
            else printf '  %s\n' "$name"
            fi
        fi
    done
    exit 0
fi

name=$1
valid_name "$name" || fail "Укажи имя приложения одним словом, например fallout2. Ветка main предназначена для REA."
dir="_reference/$name"
if [ -e "$dir" ] || [ -L "$dir" ]; then
    workspace_exists "$name" || fail "Проверь существующую папку $dir. Структура отличается от ожидаемой."
    [ "$(basename "$(cd "$dir" && pwd -P)")" = "$name" ] || fail "Проверь регистр имени $name."
fi

if [ "$name" != "$current" ]; then
    if git show-ref --verify --quiet "refs/heads/$name"; then
        git switch --quiet --no-overwrite-ignore --no-guess "$name"
    else
        git switch --quiet --no-overwrite-ignore --no-track -c "$name" main
    fi
fi

git check-ignore -q "$dir/docs/STATUS.md" || fail "Папка $dir должна быть исключена из Git."
if [ ! -e "$dir" ]; then
    mkdir -p _reference
    mkdir "$dir"
    for part in $folders; do mkdir "$dir/$part"; done
    cat > "$dir/docs/STATUS.md" <<EOF
# $name

## Цель

## Входные файлы и версия

## Проверенные факты и ссылки на подтверждения

## Гипотезы и открытые вопросы

## Следующий шаг

Проверить содержимое \`original/\` и уточнить цель первого исследования.
EOF
fi
workspace_exists "$name" || fail "Проверь структуру $dir."
printf '%s\n' "$dir"
