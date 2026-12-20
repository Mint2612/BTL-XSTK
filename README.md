# Phân tích các yếu tố ảnh hưởng đến TDP của vi xử lí Intel

Bài tập lớn môn **Xác suất Thống kê (MT2013)** - Lớp L16 - Nhóm 19
Trường Đại học Bách Khoa - ĐHQG-HCM
Giảng viên hướng dẫn: TS. Hồ Tuấn Đức

## 1. Giới thiệu

Đề tài nghiên cứu mối liên hệ giữa **TDP** (Thermal Design Power - công suất thiết kế nhiệt, đơn vị W) và các thông số kĩ thuật của vi xử lí Intel: số nhân, xung nhịp cơ bản, tiến trình sản xuất, phân khúc thiết bị và tùy chọn nhúng.

Các phương pháp được dùng: thống kê mô tả; khoảng tin cậy (t và bootstrap); kiểm định một mẫu (trung bình, tỉ lệ, phương sai); kiểm định tương quan (Pearson, Spearman, tương quan riêng phần); ANOVA một và hai nhân tố, Tukey HSD, Kruskal-Wallis; so sánh hai mẫu về trung bình, phương sai và tỉ lệ; kiểm định độc lập χ²; hồi quy tuyến tính đơn và bội (sai số chuẩn bền vững HC3, khoảng dự báo, mô hình có tương tác).

Toàn bộ code nằm trong một file duy nhất: `code.R`.

## 2. Dữ liệu

- File: `Intel_CPUs.csv` (Kaggle, tổng hợp từ Intel ARK và Game-Debate)
- Ban đầu: 2.283 quan trắc, 45 cột
- Sau tiền xử lí: **2.159 quan trắc, 6 biến**, không còn giá trị khuyết

| Biến | Loại | Vai trò | Đơn vị |
|---|---|---|---|
| `TDP` | Định lượng | **Y** | W |
| `nb_of_Cores` | Định lượng | X | nhân |
| `Processor_Base_Frequency` | Định lượng | X | GHz |
| `Lithography` | Định lượng | X | nm |
| `Vertical_Segment` | Định tính (Desktop, Mobile, Server, Embedded) | X | - |
| `Embedded_Options_Available` | Định tính (No, Yes) | X | - |

Ngoài ra, ở phần ANOVA hai nhân tố, biến `Lithography` được gộp thành thế hệ tiến trình 2 mức: "≤ 22 nm" (14 nm và 22 nm) và "> 22 nm".

## 3. Yêu cầu

- R (khuyến nghị >= 4.0), chạy được trong RStudio hoặc `Rscript`
- **Không cần cài thêm thư viện**, code chỉ dùng R base

## 4. Cách chạy

### 4.1. Chạy trực tiếp bằng R

1. Đặt thư mục làm việc là thư mục chứa `code.R`.
2. Đặt `Intel_CPUs.csv` đúng đường dẫn mặc định (`archive/Intel_CPUs.csv`, tính từ thư mục chứa `code.R`), hoặc sửa đường dẫn ở đầu file:
   ```r
   DATA_PATH <- "archive/Intel_CPUs.csv"
   ```
3. Chạy toàn bộ file (`Ctrl+Shift+S` trong RStudio, hoặc `source("code.R")`).

Bảng và hình được tạo tự động trong thư mục làm việc hiện tại (`bang/` và `hinh/`).

### 4.2. Chạy bằng Docker (tùy chọn)

- Trong máy cá nhân (đứng ở thư mục gốc của dự án):
  ```bash
  docker build -t xstk .devcontainer
  docker run --rm -v "$PWD":/work -w /work xstk bash run.sh
  ```
- Trong GitHub workspace:
  ```bash
  bash run.sh
  ```

### 4.3. Tham số cấu hình

Các tham số ở phần cấu hình đầu file:

| Tham số | Mặc định | Ý nghĩa |
|---|---|---|
| `DATA_PATH` | `archive/Intel_CPUs.csv` | Đường dẫn tới `Intel_CPUs.csv`, tính từ thư mục chứa `code.R` (sửa nếu đặt file ở nơi khác) |
| `ALPHA` | 0.05 | Mức ý nghĩa của các kiểm định |
| `SEED` | 2026 | Cố định việc chia tập huấn luyện / kiểm tra và lấy mẫu bootstrap |
| `TRAIN_PCT` | 0.8 | Tỉ lệ tập huấn luyện (80/20) |
| `MU0` | 65 | Mốc kiểm định một mẫu: TDP trung bình của Desktop (W) |
| `P0` | 0.5 | Mốc kiểm định tỉ lệ CPU có tùy chọn nhúng |

Hai tham số khác được đặt ngay trong phần 5.7: `SIGMA0 <- 30` (mốc độ lệch chuẩn 30 W cho kiểm định phương sai một mẫu) và số lần lặp bootstrap B = 5000.

## 5. Cấu trúc code

| Phần | Nội dung | Đầu ra |
|---|---|---|
| 0 | Cấu hình và hàm tiện ích (`show_save`, `save_table`, `with_rn`, `fmt_p`, `ket_luan`) | - |
| 3 | Tiền xử lí: đọc dữ liệu, lọc 6 biến, xóa dòng khuyết, thống nhất đơn vị (MHz -> GHz), chuyển factor | Dữ liệu sạch `data` |
| 4 | Thống kê mô tả | Bảng 1-10, Hình 1-9 |
| 5.1 | Khoảng tin cậy 95% của TDP theo phân khúc; kiểm định một mẫu (t-test, Wilcoxon cho TDP Desktop; kiểm định tỉ lệ cho tùy chọn nhúng) | Bảng 11-13 |
| 5.2 | Kiểm định hệ số tương quan giữa TDP và từng biến X (Pearson, Spearman) | Bảng 14 |
| 5.3 | ANOVA một nhân tố (TDP theo phân khúc), kiểm tra giả định (Shapiro-Wilk, Bartlett, Levene), Tukey HSD | Bảng 15-17, Hình 10 |
| 5.4 | Kruskal-Wallis (kèm cỡ ảnh hưởng ε²), Wilcoxon từng cặp (hiệu chỉnh Bonferroni) | Bảng 18-19 |
| 5.5 | So sánh TDP theo tùy chọn nhúng (t-test Welch, Wilcoxon) | Bảng 20 |
| 5.6 | Hồi quy tuyến tính bội (mô hình TDP và log(TDP)), VIF, kiểm tra giả định, chọn biến theo AIC, đánh giá MAE / RMSE | Bảng 21-26, Hình 11-13 |
| 5.7 | **Mở rộng:** khoảng tin cậy bootstrap và lũy thừa t-test; kiểm định phương sai một mẫu (χ²); tương quan riêng phần; ANOVA hai nhân tố; Hodges-Lehmann và d của Cohen; so sánh hai phương sai (F-test, Levene); so sánh hai tỉ lệ và χ² độc lập; hồi quy đơn; F từng phần, HC3, khoảng dự báo, độ phủ; mô hình có tương tác | Bảng 27-47, Hình 14-18 |

## 6. Đầu ra

Mỗi bảng được lưu thành **PNG** (để chèn báo cáo) và **CSV** cùng tên.

**Thư mục `bang/`** (`bang01` ... `bang47`)

| Bảng | Nội dung |
|---|---|
| 1-2 | Tần số và tỉ lệ theo phân khúc / tùy chọn nhúng |
| 3-4 | Phân khúc x tùy chọn nhúng (số lượng, tỉ lệ %) |
| 5-6 | Thống kê TDP theo phân khúc / tùy chọn nhúng |
| 7 | Thống kê mô tả các biến định lượng |
| 8-9 | Ma trận tương quan Pearson / Spearman |
| 10 | Trung bình các biến X theo phân khúc |
| 11 | Khoảng tin cậy 95% của TDP trung bình theo phân khúc |
| 12 | Kiểm định một mẫu: TDP của Desktop so với mốc `MU0` |
| 13 | Kiểm định tỉ lệ CPU có tùy chọn nhúng |
| 14 | Kiểm định hệ số tương quan giữa TDP và các biến X |
| 15 | Bảng ANOVA một nhân tố |
| 16 | Kiểm tra giả định ANOVA |
| 17 | Tukey HSD |
| 18 | Kruskal-Wallis |
| 19 | Wilcoxon từng cặp (Bonferroni) |
| 20 | So sánh TDP giữa nhóm No và Yes |
| 21 | Hệ số hồi quy mô hình 1 |
| 22 | Độ phù hợp (R², R² hiệu chỉnh, F) của 2 mô hình |
| 23 | VIF (GVIF) của mô hình 1 |
| 24 | Kiểm tra giả định hồi quy (Shapiro-Wilk, Breusch-Pagan, điểm Cook) |
| 25 | Chọn biến theo AIC cho mô hình 2 |
| 26 | MAE, RMSE, R² trên tập kiểm tra |
| 27 | Khoảng tin cậy t và khoảng bootstrap (B = 5000) của TDP trung bình |
| 28 | Lũy thừa của t-test một mẫu (TDP Desktop so với 65 W) |
| 29 | Kiểm định phương sai một mẫu (χ²), H₀: σ = 30 W, theo từng phân khúc |
| 30 | Tương quan Pearson (CI 95%) và tương quan riêng phần với TDP |
| 31 | Thống kê TDP theo phân khúc và thế hệ tiến trình |
| 32 | ANOVA hai nhân tố (tổng bình phương loại III) |
| 33 | Kiểm tra giả định của ANOVA hai nhân tố |
| 34 | Độ bền của kết luận ANOVA hai nhân tố (TDP, log(TDP), hạng của TDP) |
| 35 | Hiệu ứng đơn giản của tiến trình trong từng phân khúc (Bonferroni) |
| 36 | Ước lượng Hodges-Lehmann cho chênh lệch TDP giữa các phân khúc |
| 37 | Cỡ ảnh hưởng (d của Cohen) của các so sánh trung bình |
| 38 | So sánh phương sai hai mẫu (F-test, Levene) |
| 39 | So sánh tỉ lệ CPU có tùy chọn nhúng giữa các phân khúc |
| 40 | Kiểm định độc lập χ² giữa phân khúc và tùy chọn nhúng (V Cramér) |
| 41 | Hồi quy đơn TDP ~ X và hệ số tương ứng trong hồi quy bội |
| 42 | Kiểm định F từng phần và hệ số chuẩn hóa của mô hình 1 |
| 43 | Sai số chuẩn OLS và sai số chuẩn bền vững HC3 của mô hình 1 |
| 44 | Dự báo TDP cho bốn cấu hình CPU giả định (kèm khoảng dự báo 95%) |
| 45 | Độ phủ thực tế của khoảng dự báo 95% trên tập kiểm tra |
| 46 | So sánh mô hình 1 và mô hình có tương tác (F lồng nhau, AIC, sai số kiểm tra) |
| 47 | Ảnh hưởng của số nhân lên TDP theo từng phân khúc (mô hình mở rộng) |

**Thư mục `hinh/`** (`hinh01_...` ... `hinh18_...`)

| Hình | Nội dung |
|---|---|
| 1-3 | Biến định tính: số CPU theo phân khúc, tùy chọn nhúng, tùy chọn nhúng theo phân khúc |
| 4-5 | Boxplot TDP theo phân khúc / tùy chọn nhúng |
| 6-9 | Phân bố TDP, số nhân, xung nhịp, tiến trình |
| 10 | Q-Q plot phần dư ANOVA |
| 11-12 | Biểu đồ chẩn đoán phần dư mô hình 1 / mô hình 2 |
| 13 | TDP thực tế và TDP dự báo trên tập kiểm tra |
| 14 | Khoảng tin cậy của TDP trung bình theo phân khúc (t và bootstrap) |
| 15 | Phân tán của TDP |
| 16 | Khoảng tin cậy đồng thời Tukey HSD |
| 17 | Biểu đồ tương tác giữa phân khúc và thế hệ tiến trình |
| 18 | Hồi quy đơn TDP theo số nhân và phần dư |

### Đối chiếu số bảng và hình giữa code và báo cáo

**Số trong code không trùng số trong báo cáo.** Code đánh số theo thứ tự chạy (các phân tích gốc là 1-26, phần mở rộng 5.7 nối tiếp thành 27-47), còn báo cáo đánh số theo thứ tự xuất hiện trong bài và có thêm Bảng 1-4 (mô tả biến, mục tiêu, tiền xử lí...) cùng Bảng 43 (tổng hợp) không có file tương ứng. Số liệu trong hai nơi là một. Ví dụ `bang41.csv` (hồi quy đơn) là **Bảng 33** trong báo cáo, còn **Bảng 41** của báo cáo (sai số dự báo trên tập kiểm tra) là `bang26`.

**Bảng** (file `bangNN` -> số trong báo cáo):

| File `bang` | Báo cáo | File `bang` | Báo cáo | File `bang` | Báo cáo |
|---|---|---|---|---|---|
| 01 | Bảng 5 | 17 | Bảng 23 | 33 | chưa có bảng riêng |
| 02 | Bảng 6 | 18 | Bảng 28 | 34 | Bảng 26 |
| 03 | Bảng 7 | 19 | Bảng 29 | 35 | Bảng 27 |
| 04 | Bảng 8 | 20 | Bảng 30 | 36 | chưa có bảng riêng |
| 05 | Bảng 9 | 21 | Bảng 34 | 37 | chưa có bảng riêng |
| 06 | Bảng 10 | 22 | Bảng 36 | 38 | Bảng 31 |
| 07 | Bảng 11 | 23 | Bảng 37 | 39 | Bảng 32 |
| 08 | Bảng 12 | 24 | Bảng 38 | 40 | chưa có bảng riêng |
| 09 | Bảng 13 | 25 | Bảng 39 | 41 | Bảng 33 |
| 10 | Bảng 14 | 26 | Bảng 41 | 42 | Bảng 35 |
| 11 | Bảng 15 | 27 | chưa có bảng riêng | 43 | Bảng 40 |
| 12 | Bảng 16 | 28 | chưa có bảng riêng | 44 | chưa có bảng riêng |
| 13 | Bảng 17 | 29 | Bảng 18 | 45 | chưa có bảng riêng |
| 14 | Bảng 19 | 30 | Bảng 20 | 46 | chưa có bảng riêng |
| 15 | Bảng 21 | 31 | Bảng 24 | 47 | Bảng 42 |
| 16 | Bảng 22 | 32 | Bảng 25 | | |

**Hình** (file `hinhNN_...` -> số trong báo cáo): hình 1-10 trùng số với báo cáo; hình 11-13 của code ứng với **Hình 13-15**; hình 17 -> **Hình 11**; hình 18 -> **Hình 12**; hình 14, 15, 16 chưa có trong báo cáo.

## 7. Kết quả chính

- TDP trung bình theo phân khúc: Server (97,8 W) > Desktop (65,9 W) > Embedded (35,8 W) > Mobile (25,2 W). ANOVA, Kruskal-Wallis và Tukey / Wilcoxon đều cho thấy 6 cặp phân khúc đều khác nhau có ý nghĩa.
- TDP của Desktop không khác mốc 65 W có ý nghĩa (p = 0,4961 với t-test, 0,7256 với Wilcoxon).
- Tỉ lệ CPU có tùy chọn nhúng là 24,8%, khác 50% có ý nghĩa; nhóm có tùy chọn nhúng có TDP thấp hơn nhóm không có.
- Độ lệch chuẩn của TDP không khác 30 W ở Desktop (p = 0,4013) nhưng khác ở Mobile, Server và Embedded (sát ngưỡng).
- TDP tương quan dương với số nhân (r = 0,619) và xung nhịp (r = 0,463); tiến trình có tương quan rất yếu và đổi dấu khi kiểm soát các biến khác (tương quan riêng phần).
- ANOVA hai nhân tố: giữa phân khúc và thế hệ tiến trình có tương tác có ý nghĩa (F = 21,70; p < 0,001), bền vững qua log(TDP) và ANOVA trên hạng. Tiến trình ≤ 22 nm làm TDP thấp hơn ở Desktop nhưng cao hơn ở Server, không khác biệt ở Mobile.
- So sánh hai mẫu: phương sai TDP khác nhau giữa nhóm có và không có tùy chọn nhúng (tỉ số 2,25) và giữa 5/6 cặp phân khúc (trừ Embedded - Desktop). Tỉ lệ CPU có tùy chọn nhúng không khác nhau giữa Desktop, Mobile và Server; mối liên hệ giữa phân khúc và tùy chọn nhúng (V = 0,475) hoàn toàn đến từ Embedded.
- Hồi quy đơn: hệ số của tiến trình đổi dấu giữa hồi quy đơn (−0,121) và hồi quy bội (+0,245) do nhiễu bởi số nhân và xung nhịp.
- Mô hình 1 (TDP) có R² = 0,7844 (huấn luyện) và R² = 0,7389 (kiểm tra), MAE = 15,73 W, RMSE = 21,51 W; tốt hơn mô hình 2 (log TDP) về dự báo theo Watt.
- Sai số chuẩn bền vững HC3 không làm đổi kết luận về ý nghĩa của các hệ số của mô hình 1.
- Khoảng dự báo 95% phủ chung 94,0% trên tập kiểm tra nhưng chỉ 84,4% với Server.
- Mô hình có tương tác số nhân × phân khúc tốt hơn mô hình 1 có ý nghĩa (F = 18,94; p < 0,001), ảnh hưởng của mỗi nhân từ 3,8 W (Server) đến 8,7 W (Desktop), nhưng cải thiện dự báo nhỏ (RMSE giảm khoảng 1,2%) nên mô hình 1 vẫn là mô hình chính.

## 8. Lưu ý

- Nếu khung Plots của RStudio quá nhỏ, code chỉ báo thông báo và bỏ qua phần hiển thị; ảnh PNG vẫn được lưu đầy đủ.
- TDP lệch phải mạnh, giả định chuẩn / đồng nhất phương sai của ANOVA bị vi phạm, nên kết luận chính về so sánh nhóm dựa vào Kruskal-Wallis và Wilcoxon (ANOVA, Tukey chỉ để đối chiếu); với ANOVA hai nhân tố, độ bền được kiểm tra thêm trên log(TDP) và trên hạng.
- Kiểm định χ² một mẫu và F-test phương sai nhạy với giả định phân phối chuẩn (độ nhọn của Mobile, Server, Embedded lớn hơn 3), nên p-value chỉ mang tính gần đúng.
- Các giả định của hồi quy (phần dư chuẩn, phương sai không đổi) bị vi phạm ở cả hai mô hình; kết luận về ý nghĩa của hệ số được kiểm chứng lại bằng sai số chuẩn bền vững HC3. Khoảng dự báo vẫn nhạy với phương sai thay đổi (độ phủ của Server thấp).
- Mô hình log(TDP) được đưa về đơn vị Watt (nhân hệ số hiệu chỉnh) trước khi tính MAE và RMSE để so sánh công bằng với mô hình 1.
- Kết quả hồi quy và bootstrap lặp lại được nhờ `set.seed(SEED)`.

## 9. Thành viên

| STT | Họ và tên | MSSV |
|---|---|---|
| 1 | Lê Quốc Thái | 2313097 |
| 2 | Phạm Ngọc Đức Toàn | 2313496 |
| 3 | Nguyễn Minh Duy | 2513682 |
| 4 | Văn Viết Đức | 2310812 |
| 5 | Nguyễn Đức Duy | 2210510 |
