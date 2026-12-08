#!/bin/bash

# ==============================================================================
# ⚠️ 중요 안내: 권한 관련
# ==============================================================================
echo -e "\033[1;33m======================================================================\033[0m"
echo -e "\033[1;33m⚠️  안내: Starship 및 필수 패키지를 설치하기 위해 관리자 권한이 필요할 수 있습니다.\033[0m"
echo -e "\033[1;33m    진행 도중 터미널에서 'sudo 비밀번호'를 물어보면 입력해 주세요.\033[0m"
echo -e "\033[1;33m    (주의: 이 스크립트 자체를 sudo로 실행하지 마세요! ./setup_env.sh 로 실행)\033[0m"
echo -e "\033[1;33m======================================================================\033[0m"
echo ""
sleep 1

# ==============================================================================
# 함수 정의: 필수 패키지 점검 및 자동 설치
# ==============================================================================
check_dependencies() {
    echo -e "\n📦 [필수 패키지 점검 시작]"
    
    # 1. 우분투 환경일 경우 vim-tiny 사전 체크 및 제거 (apt 사용)
    if command -v apt &> /dev/null; then
        if dpkg -s vim-tiny &> /dev/null; then
            echo "  ⚠️ 우분투 기본 제공용 가벼운 버전(vim-tiny)이 감지되었습니다."
            echo "  🛠️ 원활한 Vim 플러그인 구동을 위해 vim-tiny를 제거합니다... (관리자 권한 필요)"
            sudo apt purge -y vim-tiny
            sudo apt autoremove -y
        fi
    fi

    # 2. 필수 패키지 목록 검사
    local REQUIRED_PKGS=("curl" "git" "vim")
    local MISSING_PKGS=()

    for pkg in "${REQUIRED_PKGS[@]}"; do
        if ! command -v "$pkg" &> /dev/null; then
            MISSING_PKGS+=("$pkg")
        fi
    done

    # 3. 누락된 패키지 일괄 설치 (apt 사용)
    if [ ${#MISSING_PKGS[@]} -gt 0 ]; then
        echo "  ⚠️ 다음 패키지가 부족합니다: ${MISSING_PKGS[*]}"
        echo "  🛠️ 누락된 패키지 설치를 진행합니다..."
        sudo apt update -y
        sudo apt install -y "${MISSING_PKGS[@]}"
        echo "  ✅ 필수 패키지 설치 완료!"
    else
        echo "  ✅ 환경 구축에 필요한 모든 패키지(curl, git, vim)가 이미 준비되어 있습니다."
    fi
}

# ==============================================================================
# 함수 정의: Starship 설치 및 설정 갱신
# ==============================================================================
install_starship() {
    echo -e "\n⭐️ [Starship 프롬프트 설정 시작]"

    if command -v starship &> /dev/null; then
        echo "  ✅ Starship 프로그램이 이미 설치되어 있습니다. (프로그램 설치 건너뜀)"
    else
        echo "  📦 Starship 프로그램이 없습니다. 다운로드 및 설치를 진행합니다..."
        curl -sS https://starship.rs/install.sh | sh -s -- -y
    fi

    if ! grep -q 'starship init bash' "$HOME/.bashrc"; then
        echo "  🔗 ~/.bashrc 파일에 Starship을 연결합니다..."
        echo 'eval "$(starship init bash)"' >> "$HOME/.bashrc"
    else
        echo "  ✅ ~/.bashrc에 이미 Starship이 연결되어 있습니다."
    fi

    STARSHIP_CONFIG_DIR="$HOME/.config"
    mkdir -p "$STARSHIP_CONFIG_DIR"

    if [ -f "$STARSHIP_CONFIG_DIR/starship.toml" ]; then
        echo "  🔄 기존 starship.toml 설정이 존재합니다. 최신 스크립트 내용으로 덮어씁니다."
    else
        echo "  📝 새로운 starship.toml 설정을 작성합니다..."
    fi

    cat << 'EOF' > "$STARSHIP_CONFIG_DIR/starship.toml"
# Git 브랜치 상태 (오리지널 파워라인 기호 및 초록색)
[git_branch]
symbol = " "
style = "bold green"
format = "[$symbol$branch]($style) "

# Git 작업 상태 (기호 옆에 수정/삭제된 파일 개수 표시)
[git_status]
format = '([$conflicted ](bold red))([$staged ](bold green))([$modified ](bold yellow))([$deleted ](bold red))([$renamed ](bold blue))([$untracked ](bold cyan))([$stashed ](bold blue))([$ahead_behind ](bold purple))'
conflicted = "✘$count"
staged = "+$count"
modified = "~$count"
deleted = "-$count"
untracked = "?$count"
renamed = "»$count"
stashed = "≡$count"
ahead = "⇡$count"
behind = "⇣$count"
diverged = "⇕"

# 파이썬 가상환경 (어느 경로에서든 항상 파이썬 버전이 표시되도록 강제 감지)
[python]
symbol = "🐍 "
format = '[$symbol(\[$virtualenv\] )$version]($style) '
detect_env_vars = ["USER"]

# 🤖 ROS 2 도메인 ID 표시
[env_var.ROS_DOMAIN_ID]
variable = "ROS_DOMAIN_ID"
format = "🤖 [ROS_DOMAIN:$env_value]($style) "
style = "bold bright-blue"
disabled = false
EOF
    echo "  ✔️ Starship 최신 설정 반영 완료!"
}

# ==============================================================================
# 함수 정의: Vim-Airline 설치 및 설정 갱신
# ==============================================================================
install_vim_airline() {
    echo -e "\n📝 [Vim-Airline 환경 설정 시작]"

    VIM_PLUG_PATH="$HOME/.vim/autoload/plug.vim"
    if [ ! -f "$VIM_PLUG_PATH" ]; then
        echo "  📦 vim-plug가 없습니다. 다운로드 및 설치를 진행합니다..."
        curl -fLo "$VIM_PLUG_PATH" --create-dirs \
            https://raw.githubusercontent.com/junegunn/vim-plug/master/plug.vim
    else
        echo "  ✅ vim-plug 플러그인 매니저가 이미 설치되어 있습니다."
    fi

    if [ -f "$HOME/.vimrc" ]; then
        echo "  💾 기존 .vimrc 파일이 존재합니다. 기존 파일은 .vimrc.backup으로 백업하고 최신 설정으로 덮어씁니다."
        mv "$HOME/.vimrc" "$HOME/.vimrc.backup"
    else
        echo "  📝 새로운 .vimrc 설정을 작성합니다..."
    fi

    cat << 'EOF' > "$HOME/.vimrc"
" --- 플러그인 관리자 설정 ---
call plug#begin('~/.vim/plugged')
Plug 'vim-airline/vim-airline'
Plug 'vim-airline/vim-airline-themes'
call plug#end()

" --- Airline 전용 설정 ---
let g:airline#extensions#tabline#enabled = 1
let g:airline_powerline_fonts = 1

" --- 기본 및 들여쓰기 설정 ---
set nu ruler laststatus=2
set autoindent cindent smartindent smarttab
set tabstop=4 softtabstop=4 shiftwidth=4

" --- 검색 및 편집 편의 ---
set hlsearch incsearch showmatch smartcase
set scrolloff=2 wildmode=longest,list bs=eol,start,indent
set history=1000

" --- 파일 저장 및 구문 강조 ---
set autowrite autoread
if has("syntax") | syntax on | endif

" --- 마지막 커서 위치 기억 ---
au BufReadPost *
\ if line("'\"") > 0 && line("'\"") <= line("$") |
\ exe "norm g`\"" |
\ endif

" --- 단축키 설정 ---
nnoremap <F2> :bp<CR>
nnoremap <F3> :bn<CR>
EOF

    echo "  ⚙️ Vim 플러그인 설정을 동기화 및 적용합니다..."
    vim +PlugInstall +qall
    echo "  ✔️ Vim-Airline 최신 설정 반영 완료!"
}

# ==============================================================================
# 메인 메뉴 (사용자 선택)
# ==============================================================================
echo "어떤 개발 환경을 설정하시겠습니까?"
echo "  1) Starship 설치 및 설정 최신화 (터미널 쉘 프롬프트)"
echo "  2) Vim-Airline 설치 및 설정 최신화 (Vim 상태바 및 편의 설정)"
echo "  3) 둘 다 설치 및 최신화"
echo "  4) 취소"
echo ""

read -p "번호를 선택하세요 (1-4): " choice

case $choice in
    1)
        check_dependencies
        install_starship
        ;;
    2)
        check_dependencies
        install_vim_airline
        ;;
    3)
        check_dependencies
        install_starship
        install_vim_airline
        ;;
    4)
        echo "설치를 취소하고 종료합니다."
        exit 0
        ;;
    *)
        echo "잘못된 입력입니다. 1~4 사이의 숫자를 입력해 주세요."
        exit 1
        ;;
esac

echo -e "\n\033[1;32m🎉 선택하신 환경 설정 및 최신화가 모두 완료되었습니다!\033[0m"
if [[ "$choice" == "1" || "$choice" == "3" ]]; then
    echo -e "터미널에 방금 반영된 프롬프트를 즉시 적용하려면 아래 명령어를 입력하세요:"
    echo -e "👉  \033[1;36msource ~/.bashrc\033[0m"
fi
