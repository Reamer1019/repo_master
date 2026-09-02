#!/usr/bin/env bash
#
# repo_master.sh
# 小工具:管理 /etc/yum.repos.d 底下的本地 repo,並用選定的 repo 安裝套件
#
# 功能一:互動式建立新的 .repo 檔案
# 功能二:列出現有 repo,複選後只用這些 repo 安裝指定套件
#
set -euo pipefail

REPO_DIR="/etc/yum.repos.d"

# ---------- 共用工具 ----------

require_root() {
    if [[ $EUID -ne 0 ]]; then
        echo "此腳本需要 root 權限(要寫入 ${REPO_DIR}、執行 dnf install),請用 sudo 重新執行。" >&2
        exit 1
    fi
}

# ---------- 功能一:建立 .repo 檔 ----------

create_repo() {
    echo "=== 建立新的 .repo 檔案 ==="

    read -rp "REPO NAME(repo id,也會是檔名,建議只用英數字/底線/減號): " repo_name
    if [[ -z "$repo_name" ]]; then
        echo "REPO NAME 不能為空,取消。" >&2
        return 1
    fi
    if [[ "$repo_name" =~ [^A-Za-z0-9._-] ]]; then
        echo "警告: REPO NAME 含有特殊字元,可能造成 repo 檔案解析異常,仍會照原樣建立。" >&2
    fi

    local repo_file="${REPO_DIR}/${repo_name}.repo"
    if [[ -e "$repo_file" ]]; then
        read -rp "檔案 ${repo_file} 已存在,要覆蓋嗎? [y/N]: " overwrite
        if [[ ! "$overwrite" =~ ^[Yy]$ ]]; then
            echo "已取消。"
            return 0
        fi
    fi

    read -rp "REPO DESCRIPTION: " repo_desc
    read -rp "BASEURL(例如 /pgdata/edb/repo,不用加 file://): " base_path

    # 去掉結尾多餘的斜線
    base_path="${base_path%/}"
    if [[ "$base_path" != /* ]]; then
        echo "警告: BASEURL 看起來不是絕對路徑(沒有以 / 開頭),仍會照原樣寫入。" >&2
    fi

    cat > "$repo_file" <<EOF
[${repo_name}]
name=${repo_desc}
baseurl=file://${base_path}
enabled=1
gpgcheck=0
EOF

    echo
    echo "已建立 ${repo_file}:"
    echo "-----------------------------------"
    cat "$repo_file"
    echo "-----------------------------------"
}

# ---------- 功能二:選 repo 安裝套件 ----------

list_repo_ids() {
    # 從所有 .repo 檔案裡解析出 [repo-id] 區段名稱,找不到就回傳空清單(不當作錯誤)
    grep -h -oP '^\[\K[^]]+' "${REPO_DIR}"/*.repo 2>/dev/null | sort -u || true
}

install_from_repos() {
    echo "=== 從現有 repo 選擇並安裝套件 ==="

    mapfile -t repo_ids < <(list_repo_ids)

    if [[ ${#repo_ids[@]} -eq 0 ]]; then
        echo "在 ${REPO_DIR} 底下找不到任何 repo 區段。" >&2
        return 1
    fi

    echo "找到以下 repo:"
    local i=1
    for id in "${repo_ids[@]}"; do
        printf "  %2d) %s\n" "$i" "$id"
        ((i++))
    done

    echo
    read -rp "請選擇要啟用的 repo 編號(可用空白或逗號分隔多選,例如 1 3 4): " selection

    selection="${selection//,/ }"
    local selected_ids=()
    for num in $selection; do
        if ! [[ "$num" =~ ^[0-9]+$ ]] || (( num < 1 || num > ${#repo_ids[@]} )); then
            echo "忽略無效輸入: $num" >&2
            continue
        fi
        selected_ids+=("${repo_ids[$((num-1))]}")
    done

    if [[ ${#selected_ids[@]} -eq 0 ]]; then
        echo "沒有選到任何有效的 repo,取消。" >&2
        return 1
    fi

    local IFS=,
    local enable_str="${selected_ids[*]}"
    unset IFS

    echo
    echo "已選擇的 repo: ${enable_str}"
    read -rp "請輸入要安裝的套件名稱(可空白分隔多個): " packages

    if [[ -z "$packages" ]]; then
        echo "沒有輸入套件名稱,取消。" >&2
        return 1
    fi

    echo
    echo "即將執行:"
    echo "dnf install --disablerepo='*' --enablerepo=${enable_str} --refresh -y ${packages}"
    read -rp "確認執行? [y/N]: " confirm
    if [[ ! "$confirm" =~ ^[Yy]$ ]]; then
        echo "已取消。"
        return 0
    fi

    # --refresh: 本地/離線 repo 的內容可能剛被改過(例如剛用功能一補了新
    # rpm、重跑過 createrepo_c),不加這個 dnf 會沿用舊的 metadata 快取,
    # 誤判「repo 裡沒有這個套件/相依」而失敗。
    # shellcheck disable=SC2086
    dnf install --disablerepo='*' --enablerepo="${enable_str}" --refresh -y ${packages}
}

# ---------- 主選單 ----------

main() {
    require_root

    echo "=========================================="
    echo " Local Repo 管理小工具"
    echo "=========================================="
    echo "1) 建立新的 .repo 檔案"
    echo "2) 從現有 repo 選擇並安裝套件"
    echo "q) 離開"
    read -rp "請選擇功能: " choice

    case "$choice" in
        1) create_repo ;;
        2) install_from_repos ;;
        q|Q) echo "掰。"; exit 0 ;;
        *) echo "無效選項。" >&2; exit 1 ;;
    esac
}

main "$@"
