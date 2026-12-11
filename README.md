# repo_master

管理 `/etc/yum.repos.d` 中本地（離線）repo 的互動式小工具，提供建立 repo 設定檔與從指定 repo 安裝套件兩個功能。

## 背景

在無對外網路的環境安裝套件時，常需要手動撰寫 `.repo` 檔，或用一長串 `dnf` 參數指定只從某個本地 repo 安裝。本工具把這兩件事改成互動式操作，減少打錯參數的機會。

## 功能

1. **建立 `.repo` 檔**：詢問 repo name、description、baseurl，自動加上 `enabled=1`、`gpgcheck=0`，寫入 `/etc/yum.repos.d/<name>.repo`。
2. **從指定 repo 安裝套件**：列出目前所有 repo id 供選擇（可複選），輸入套件名稱後執行：

   ```bash
   dnf install --disablerepo='*' --enablerepo=<選擇的 repo> --refresh -y <套件>
   ```

   固定加上 `--refresh`，避免本地 repo 剛更新（例如新增 rpm、重跑 `createrepo_c`）後，dnf 仍使用舊的 metadata 快取而找不到套件或相依。

## 快速開始

```bash
chmod +x repo_master.sh
sudo ./repo_master.sh
```

啟動後輸入 `1` 或 `2` 選擇功能，輸入 `q` 離開。

## 需求

- root 權限（需寫入 `/etc/yum.repos.d` 並執行 `dnf install`）
- `dnf`（RHEL、CentOS、Rocky Linux、AlmaLinux）

## 授權

[MIT](./LICENSE)
