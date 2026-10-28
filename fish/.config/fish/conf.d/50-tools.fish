# Инструменты и агенты.

abbr -a d docker
abbr -a r rails
abbr -a h herdr
abbr -a hm hermes
abbr -a a 'omarchy-agent --inline'
abbr -a mup 'MISE_MINIMUM_RELEASE_AGE=0 mise up'

# Агенты: короткие — как в bash-слое Omarchy, длинные — свои, без ограничений
abbr -a c 'opencode --auto'
abbr -a cx 'claude --permission-mode auto'
abbr -a cy 'codex --approve-for-me'
abbr -a ccx 'claude --dangerously-skip-permissions'
abbr -a ccxr 'claude --dangerously-skip-permissions --continue'

# Shift+Enter = перенос строки в классическом CLI Hermes внутри herdr.
# Hermes включает расширенные клавиши (modifyOtherKeys) только для терминалов из
# своего списка, а в панели herdr TERM_PROGRAM=herdr, которого там нет, поэтому
# Shift+Enter приходит как обычный Enter и отправляет сообщение. Панель herdr —
# ядро Ghostty, так что Hermes получает ровно то, что получил бы в Ghostty.
# Upstream: issue #100169, PR #100186 (делает то же по HERDR_ENV); удалить после мержа.
# Восстановление сессий herdr тоже идёт через эту функцию: herdr печатает
# `hermes --resume <id>` в fish.
function hermes --wraps hermes --description 'hermes; в herdr — с Shift+Enter'
    if set -q HERDR_ENV
        TERM_PROGRAM=ghostty command hermes $argv
    else
        command hermes $argv
    end
end

function n --description 'nvim; без аргументов — текущий каталог'
    if test (count $argv) -eq 0
        nvim .
    else
        nvim $argv
    end
end

function v --wraps nvim --description nvim
    nvim $argv
end

function cc-peek --description 'открыть последнюю картинку, вставленную в Claude Code'
    set -l f (command ls -t ~/.claude/image-cache/*/*.png 2>/dev/null | head -1)
    if test -z "$f"
        echo "no pasted image yet in ~/.claude/image-cache/"
        return 1
    end
    imv "$f" &
end
