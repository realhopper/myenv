#!/bin/bash

echo -e "\033[1;33m======================================================================\033[0m"
echo -e "\033[1;33m⚠️  안내: 구버전 삭제 및 시스템 전역 설치를 위해 관리자 권한이 필요합니다.\033[0m"
echo -e "\033[1;33m======================================================================\033[0m"
echo ""

# 1. 필수 패키지 확인 및 설치
local_cmds=("curl" "wget" "unzip" "fc-cache")
missing_pkgs=()

for cmd in "${local_cmds[@]}"; do
    if ! command -v "$cmd" &> /dev/null; then
        if [ "$cmd" == "fc-cache" ]; then
            missing_pkgs+=("fontconfig")
        else
            missing_pkgs+=("$cmd")
        fi
    fi
done

if [ ${#missing_pkgs[@]} -gt 0 ]; then
    echo "📦 필수 패키지 설치 중: ${missing_pkgs[*]}"
    sudo apt update -y && sudo apt install -y "${missing_pkgs[@]}"
fi

# 2. 리뉴얼된 naver/d2-coding-font 저장소에서 최신 다운로드 주소 확인
echo -e "\033[1;36m🌐 D2Coding 공식 리포지토리(naver/d2-coding-font)에서 릴리즈를 확인합니다...\033[0m"

# 1.4.0 최신 zip 링크 추출 (API 및 릴리즈 페이지 동시 대응)
DOWNLOAD_URL=$(curl -sL -H "User-Agent: Mozilla/5.0" "https://api.github.com/repos/naver/d2-coding-font/releases" \
    | grep -oP '"browser_download_url":\s*"\Khttps://github.com/naver/d2-coding-font/releases/download/[^"]+\.zip' \
    | head -n 1)

# API 제한 대비 직접 파싱
if [ -z "$DOWNLOAD_URL" ]; then
    DOWNLOAD_PATH=$(curl -sL -H "User-Agent: Mozilla/5.0" "https://github.com/naver/d2-coding-font/releases" \
        | grep -oP 'href="\K/naver/d2-coding-font/releases/download/[^"]+\.zip' \
        | head -n 1)
    [ -n "$DOWNLOAD_PATH" ] && DOWNLOAD_URL="https://github.com$DOWNLOAD_PATH"
fi

# 만약 파싱이 실패하더라도 1.4.0 고정 링크로 즉시 연결
if [ -z "$DOWNLOAD_URL" ]; then
    DOWNLOAD_URL="https://github.com/naver/d2-coding-font/releases/download/v1.4.0/D2Coding-v1.4.0.zip"
fi

echo -e "  🔗 다운로드 URL: \033[1;32m$DOWNLOAD_URL\033[0m"

# 3. 폰트 압축 파일 다운로드
ZIP_FILE="/tmp/D2Coding_latest.zip"
echo "⬇️ 폰트 압축 파일을 다운로드합니다..."
wget -q --show-progress -O "$ZIP_FILE" "$DOWNLOAD_URL"
echo ""

if [ ! -s "$ZIP_FILE" ]; then
    echo -e "\033[1;31m❌ 파일 다운로드에 실패했습니다.\033[0m"
    rm -f "$ZIP_FILE"
    exit 1
fi

# 4. 기존 구버전/중복 D2Coding 폰트 전체 검색 및 삭제
echo -e "\033[1;33m🧹 시스템 전체 경로에서 기존 D2Coding 폰트 파일 검색 및 삭제 중...\033[0m"

FONT_SEARCH_PATHS=(
    "/usr/local/share/fonts"
    "/usr/share/fonts"
    "$HOME/.local/share/fonts"
    "$HOME/.fonts"
)

FOUND_COUNT=0
for search_path in "${FONT_SEARCH_PATHS[@]}"; do
    if [ -d "$search_path" ]; then
        OLD_FILES=$(sudo find "$search_path" -type f -iname "*d2coding*" 2>/dev/null)
        if [ -n "$OLD_FILES" ]; then
            while IFS= read -r f; do
                echo "  🗑️ 삭제: $f"
                sudo rm -f "$f"
                ((FOUND_COUNT++))
            done <<< "$OLD_FILES"
        fi
        sudo find "$search_path" -type d -iname "*d2coding*" -empty -delete 2>/dev/null
    fi
done

sudo rm -rf /usr/local/share/fonts/D2Coding

if [ "$FOUND_COUNT" -gt 0 ]; then
    echo "  ✅ 총 ${FOUND_COUNT}개의 기존 폰트 파일을 삭제했습니다."
else
    echo "  ℹ️ 정리할 기존 D2Coding 파일이 없습니다."
fi

# 5. 새 폰트 전역 설치 및 캐시 갱신
FONT_DIR="/usr/local/share/fonts/D2Coding"
echo -e "\n📦 최신 폰트를 전역 경로($FONT_DIR)에 설치합니다..."
sudo mkdir -p "$FONT_DIR"
sudo unzip -q -o "$ZIP_FILE" -d "$FONT_DIR"
rm -f "$ZIP_FILE"

echo "🔄 시스템 폰트 캐시를 갱신합니다..."
sudo fc-cache -f -v "$FONT_DIR" > /dev/null

echo -e "\n\033[1;32m🎉 D2Coding 최신 버전 설치 및 구버전 정리가 완료되었습니다!\033[0m"
echo "설치된 폰트 확인:"
fc-list : family | grep -i d2coding | sort -u
