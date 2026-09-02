# repo_master

管理 `/etc/yum.repos.d` 底下本地(離線)repo 的小工具,兩個功能:

1. **建立新的 `.repo` 檔案** — 互動式詢問 repo name、description、baseurl,自動補上 `enabled=1`、`gpgcheck=0`,寫到 `/etc/yum.repos.d/<name>.repo`。
2. **從現有 repo 選擇並安裝套件** — 列出目前所有 repo id,可複選,再輸入套件名稱,執行:
   ```
   dnf install --disablerepo='*' --enablerepo=<選的repo> --refresh -y <套件>
   ```
   固定帶 `--refresh`,避免本地 repo 內容剛更新過(例如剛補了新 rpm、重跑過 `createrepo_c`)但 dnf 還在用舊的 metadata 快取,導致誤判套件/相依不存在。

## 使用方式

```bash
chmod +x repo_master.sh
sudo ./repo_master.sh
```

啟動後選 `1` 或 `2`,依提示輸入即可;離開選 `q`。

## 需求

- root 權限(要寫入 `/etc/yum.repos.d`、執行 `dnf install`)
- `dnf`(RHEL / CentOS / Rocky / AlmaLinux 系)
