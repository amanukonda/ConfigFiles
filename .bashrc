# ============================================================
# Minimal Oh My Bash-inspired prompt
# RHEL 8
# Dependencies: Bash + Git + standard RHEL utilities
# ============================================================

# ============================================================
# RGB color helper
# ============================================================

__prompt_color() {
    printf '\001\e[38;2;%s;%s;%sm\002' "$1" "$2" "$3"
}

# Soft color palette
_PROMPT_RESET=$'\001\e[0m\002'
_PROMPT_USER=$(__prompt_color 225 168 130)
_PROMPT_DATE=$(__prompt_color 150 145 138)
_PROMPT_CYAN=$(__prompt_color 114 207 195)
_PROMPT_GREEN=$(__prompt_color 139 207 155)
_PROMPT_YELLOW=$(__prompt_color 214 189 121)
_PROMPT_RED=$(__prompt_color 217 137 137)
_PROMPT_BLUE=$(__prompt_color 130 169 216)
_PROMPT_PURPLE=$(__prompt_color 180 154 217)
_PROMPT_GRAY=$(__prompt_color 160 165 173)
_PROMPT_WHITE=$(__prompt_color 208 211 216)

# Actual ANSI sequences for Git command substitution
_GIT_RESET=$'\001\e[0m\002'
_GIT_GREEN=$'\001\e[38;2;139;207;155m\002'
_GIT_YELLOW=$'\001\e[38;2;214;189;121m\002'
_GIT_RED=$'\001\e[38;2;217;137;137m\002'

# ============================================================
# Terminal color configuration
# ============================================================

# Load default GNU LS_COLORS if available
if command -v dircolors >/dev/null 2>&1; then
    if [[ -z "$LS_COLORS" ]]; then
        eval "$(dircolors -b)"
    fi
fi

# Preserve ANSI colors when using less
LESS="${LESS:+$LESS }-R"
export LESS

# Highlight grep matches
export GREP_COLORS='ms=01;38;2;217;137;137:mc=01;38;2;217;137;137:sl=:cx=:fn=38;2;114;169;216:ln=38;2;180;154;217:bn=38;2;160;165;173:se=38;2;160;165;173'

# ============================================================
# Command aliases - native color support
# ============================================================

# Files and directories
alias ls='ls --color=auto'
alias ll='ls -lah --color=auto'
alias la='ls -A --color=auto'
alias l='ls -CF --color=auto'

# Search
alias grep='grep --color=auto'
alias egrep='grep -E --color=auto'
alias fgrep='grep -F --color=auto'

# File comparison
alias diff='diff --color=auto'

# Network interfaces and routes
alias ip='ip -color=auto'

# ============================================================
# Colored process monitoring
# ============================================================

# psh: Show processes sorted by CPU usage.
# Highlights CPU, memory and process states.

psh() {
    command ps -eo pid,ppid,user,%cpu,%mem,stat,comm --sort=-%cpu |
    awk '
    BEGIN {
        red = "\033[38;2;217;137;137m"
        yellow = "\033[38;2;214;189;121m"
        cyan = "\033[38;2;114;207;195m"
        green = "\033[38;2;139;207;155m"
        reset = "\033[0m"
    }

    NR == 1 {
        print cyan $0 reset
        next
    }

    {
        color = ""

        cpu = $4
        mem = $5
        state = $6

        if (cpu >= 50 || mem >= 20 || state ~ /^Z/) {
            color = red
        }
        else if (cpu >= 20 || mem >= 10 || state ~ /^[DT]/) {
            color = yellow
        }
        else if (state ~ /^R/) {
            color = green
        }

        if (color != "")
            print color $0 reset
        else
            print $0
    }'
}

# ============================================================
# Colored socket monitoring
# ============================================================

# ssview: Display socket information with TCP state colors.
# Defaults to listening TCP/UDP sockets with process information.
# Examples:
#   ssview
#   ssview -tan
#   ssview -tulnp
#   ssview -s

ssview() {
    if [[ $# -eq 0 ]]; then
        command ss -tulnp
    else
        command ss "$@"
    fi |
    awk '
    BEGIN {
        red = "\033[38;2;217;137;137m"
        yellow = "\033[38;2;214;189;121m"
        green = "\033[38;2;139;207;155m"
        cyan = "\033[38;2;114;207;195m"
        purple = "\033[38;2;180;154;217m"
        reset = "\033[0m"
    }

    {
        if ($1 == "Netid") {
            print cyan $0 reset
            next
        }

        state = ($1 == "State") ? $1 : \
                (($1 ~ /^(tcp|udp|u_str|u_dgr|u_seq)$/) ? $2 : $1)

        color = ""

        if (state == "LISTEN")
            color = green
        else if (state == "ESTAB")
            color = cyan
        else if (state == "TIME-WAIT")
            color = yellow
        else if (state == "CLOSE-WAIT" || state == "CLOSED")
            color = red
        else if (state == "SYN-SENT" || state == "SYN-RECV")
            color = purple

        if (color != "")
            print color $0 reset
        else
            print $0
    }'
}

# ============================================================
# Colored filesystem monitoring
# ============================================================

# dfh: Highlight filesystems with high utilization.
# Yellow >= 80%, Red >= 90%.

dfh() {
    command df -hP "$@" |
    awk '
    BEGIN {
        red = "\033[38;2;217;137;137m"
        yellow = "\033[38;2;214;189;121m"
        cyan = "\033[38;2;114;207;195m"
        reset = "\033[0m"
    }

    NR == 1 {
        print cyan $0 reset
        next
    }

    {
        usage = $5
        gsub(/%/, "", usage)

        if (usage >= 90)
            print red $0 reset
        else if (usage >= 80)
            print yellow $0 reset
        else
            print $0
    }'
}

# ============================================================
# Colored memory monitoring
# ============================================================

# freeh: Display memory usage in MB.
# Calculates actual memory pressure using available memory,
# rather than simply counting cached/buffered memory as used.

freeh() {
    command free -m |
    awk '
    BEGIN {
        red = "\033[38;2;217;137;137m"
        yellow = "\033[38;2;214;189;121m"
        cyan = "\033[38;2;114;207;195m"
        reset = "\033[0m"
    }

    /^Mem:/ {
        total = $2
        available = $7
        pressure = (total > 0) ? (total - available) * 100 / total : 0

        if (pressure >= 90)
            print red $0 reset
        else if (pressure >= 80)
            print yellow $0 reset
        else
            print $0

        next
    }

    /^Swap:/ {
        total = $2
        used = $3
        pressure = (total > 0) ? used * 100 / total : 0

        if (pressure >= 90)
            print red $0 reset
        else if (pressure >= 80)
            print yellow $0 reset
        else
            print $0

        next
    }

    NR == 1 {
        print cyan $0 reset
        next
    }

    { print }'
}

# ============================================================
# Git information
# ============================================================

__git_prompt() {
    command -v git >/dev/null 2>&1 || return 0
    git rev-parse --is-inside-work-tree >/dev/null 2>&1 || return 0

    local branch status upstream ahead behind git_dir

    branch=$(git symbolic-ref --quiet --short HEAD 2>/dev/null)
    [[ -z "$branch" ]] && branch=$(git rev-parse --short HEAD 2>/dev/null)

    status=$(git status --porcelain --untracked-files=normal 2>/dev/null) || {
        printf ' %s✗%s' "$_GIT_RED" "$_GIT_RESET"
        return 0
    }

    if [[ -n "$status" ]]; then
        printf ' %s±|%s %s✗' \
            "$_GIT_YELLOW" "$branch" "$_GIT_RED"
    else
        printf ' %s±|%s %s✓' \
            "$_GIT_YELLOW" "$branch" "$_GIT_GREEN"
    fi

    # Local ahead/behind information (no network)
    upstream=$(git rev-parse --abbrev-ref '@{upstream}' 2>/dev/null)

    if [[ -n "$upstream" ]]; then
        ahead=$(git rev-list --count '@{upstream}..HEAD' 2>/dev/null)
        behind=$(git rev-list --count 'HEAD..@{upstream}' 2>/dev/null)

        [[ "$ahead" =~ ^[0-9]+$ ]] || ahead=0
        [[ "$behind" =~ ^[0-9]+$ ]] || behind=0

        (( ahead > 0 )) && printf ' %s↑%s' "$_GIT_GREEN" "$ahead"
        (( behind > 0 )) && printf ' %s↓%s' "$_GIT_RED" "$behind"
    fi

    # Git operation state
    git_dir=$(git rev-parse --git-dir 2>/dev/null)

    if [[ -n "$git_dir" ]]; then
        [[ -f "$git_dir/MERGE_HEAD" ]] &&
            printf ' %sMERGING' "$_GIT_RED"

        [[ -d "$git_dir/rebase-merge" || -d "$git_dir/rebase-apply" ]] &&
            printf ' %sREBASING' "$_GIT_RED"

        [[ -f "$git_dir/CHERRY_PICK_HEAD" ]] &&
            printf ' %sCHERRY-PICK' "$_GIT_RED"
    fi

    printf '%s' "$_GIT_RESET"
}

# ============================================================
# Python virtual environment
# ============================================================

__venv_prompt() {
    [[ -n "$VIRTUAL_ENV" ]] &&
        printf ' %s(%s)%s' \
        "$_PROMPT_BLUE" "$(basename "$VIRTUAL_ENV")" "$_PROMPT_RESET"
}

# ============================================================
# Prompt generator
# ============================================================

__set_prompt() {
    local rc=$?

    local user_color="$_PROMPT_USER"
    local arrow_color="$_PROMPT_GRAY"
    local ssh_indicator=""

    # Root session warning
    [[ $EUID -eq 0 ]] && user_color="$_PROMPT_RED"

    # Failed command indicator
    [[ $rc -ne 0 ]] && arrow_color="$_PROMPT_RED"

    # SSH session indicator
    if [[ -n "$SSH_CONNECTION" || -n "$SSH_CLIENT" ]]; then
        ssh_indicator=" ${_PROMPT_PURPLE}[SSH]${_PROMPT_RESET}"
    fi

    # Build prompt
    PS1="${_PROMPT_DATE}\t${_PROMPT_RESET} "
    PS1+="${user_color}\u@\h${_PROMPT_RESET}"
    PS1+="${ssh_indicator}"
    PS1+=" ${_PROMPT_WHITE}\W${_PROMPT_RESET}"
    PS1+='$(__venv_prompt)'
    PS1+='$(__git_prompt)'
    PS1+="${arrow_color}|→${_PROMPT_RESET} "
}

PROMPT_COMMAND=__set_prompt
