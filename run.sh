#!/usr/bin/env bash
# Chạy toàn bộ phân tích: kết quả nằm trong bang/ và hinh/
set -euo pipefail
cd "$(dirname "$0")"
export LANG=C.UTF-8 LC_ALL=C.UTF-8   # để R đọc và vẽ đúng tiếng Việt
# Máy không có màn hình nên khung Plots được thay bằng thiết bị PNG "rỗng"
Rscript -e 'options(device = function(...) png(nullfile(), width = 1600, height = 1200, res = 200)); source("code.R", encoding = "UTF-8")'
