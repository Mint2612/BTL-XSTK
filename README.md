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
| 0 | Cấu hình và hàm tiện ích (`show_save`, `save_table`, `show_console`, `with_rn`, `fmt_p`, `ket_luan`) | - |
| 3 | Tiền xử lí: đọc dữ liệu, lọc 6 biến, xóa dòng khuyết, thống nhất đơn vị (MHz -> GHz), chuyển factor | Dữ liệu sạch `data` |
| 4 | Thống kê mô tả | Bảng 5-14, Hình 1-9 |
| 5.1 | Khoảng tin cậy 95% của TDP theo phân khúc; kiểm định một mẫu (t-test, Wilcoxon cho TDP Desktop; kiểm định tỉ lệ cho tùy chọn nhúng) | Bảng 15-17 |
| 5.2 | Kiểm định hệ số tương quan giữa TDP và từng biến X (Pearson, Spearman) | Bảng 19 |
| 5.3 | ANOVA một nhân tố (TDP theo phân khúc), kiểm tra giả định (Shapiro-Wilk, Bartlett, Levene), Tukey HSD | Bảng 21-23, Hình 10 |
| 5.4 | Kruskal-Wallis (kèm cỡ ảnh hưởng ε²), Wilcoxon từng cặp (hiệu chỉnh Bonferroni) | Bảng 28-29 |
| 5.5 | So sánh TDP theo tùy chọn nhúng (t-test Welch, Wilcoxon) | Bảng 30 |
| 5.6 | Hồi quy tuyến tính bội (mô hình TDP và log(TDP)), VIF, kiểm tra giả định, chọn biến theo AIC, đánh giá MAE / RMSE | Bảng 34, 36-39, 41, Hình 13-15 |
| 5.7 | Mở rộng: kiểm định phương sai một mẫu (χ²); tương quan riêng phần; ANOVA hai nhân tố; so sánh hai phương sai (F-test, Levene); so sánh hai tỉ lệ và χ² độc lập; hồi quy đơn; F từng phần, HC3, khoảng dự báo; mô hình có tương tác | Bảng 18, 20, 24-27, 31-33, 35, 40, 42, Hình 11-12 |

## 6. Đầu ra

Số trong tên file **trùng với số Bảng / Hình trong báo cáo**. Mỗi bảng được lưu thành **PNG** (để chèn báo cáo) và **CSV** cùng tên. Mỗi lần chạy, code xóa sạch kết quả cũ trong `bang/` và `hinh/`, nên hai thư mục luôn chỉ chứa đúng các bảng và hình của báo cáo.

Bảng 1-4 và Bảng 43 của báo cáo (mô tả biến, mục tiêu, điều kiện áp dụng, tiền xử lí, tổng hợp kết quả) được lập trực tiếp trong báo cáo nên không có file ở đây.

**Thư mục `bang/`** (`bang05` ... `bang42`)

| Bảng | Nội dung |
|---|---|
| 5-6 | Tần số và tỉ lệ theo phân khúc / tùy chọn nhúng |
| 7-8 | Phân khúc x tùy chọn nhúng (số lượng, tỉ lệ %) |
| 9-10 | Thống kê TDP theo phân khúc / tùy chọn nhúng |
| 11 | Thống kê mô tả các biến định lượng |
| 12-13 | Ma trận tương quan Pearson / Spearman |
| 14 | Trung bình các biến X theo phân khúc |
| 15 | Khoảng tin cậy 95% của TDP trung bình theo phân khúc |
| 16 | Kiểm định một mẫu: TDP của Desktop so với mốc `MU0` |
| 17 | Kiểm định tỉ lệ CPU có tùy chọn nhúng |
| 18 | Kiểm định phương sai một mẫu (χ²), H₀: σ = 30 W |
| 19 | Kiểm định hệ số tương quan giữa TDP và các biến X |
| 20 | Tương quan Pearson (CI 95%) và tương quan riêng phần với TDP |
| 21 | Bảng ANOVA một nhân tố |
| 22 | Kiểm tra giả định ANOVA |
| 23 | Tukey HSD |
| 24 | Thống kê TDP theo phân khúc và thế hệ tiến trình |
| 25 | ANOVA hai nhân tố (tổng bình phương loại III) |
| 26 | Độ bền của kết luận ANOVA hai nhân tố (TDP, log(TDP), hạng của TDP) |
| 27 | Hiệu ứng đơn giản của tiến trình trong từng phân khúc (Bonferroni) |
| 28 | Kruskal-Wallis |
| 29 | Wilcoxon từng cặp (Bonferroni) |
| 30 | So sánh TDP giữa nhóm No và Yes |
| 31 | So sánh phương sai hai mẫu (F-test, Levene) |
| 32 | So sánh tỉ lệ CPU có tùy chọn nhúng giữa các phân khúc |
| 33 | Hồi quy đơn TDP ~ X và hệ số tương ứng trong hồi quy bội |
| 34 | Hệ số hồi quy mô hình 1 |
| 35 | Kiểm định F từng phần, R² riêng phần và hệ số chuẩn hóa của mô hình 1 |
| 36 | Độ phù hợp (R², R² hiệu chỉnh, F) của 2 mô hình |
| 37 | VIF (GVIF) của mô hình 1 |
| 38 | Kiểm tra giả định hồi quy (Shapiro-Wilk, Breusch-Pagan, điểm Cook) |
| 39 | Chọn biến theo AIC cho mô hình 2 |
| 40 | Sai số chuẩn OLS và sai số chuẩn bền vững HC3 của mô hình 1 |
| 41 | MAE, RMSE, R² trên tập kiểm tra |
| 42 | Ảnh hưởng của số nhân lên TDP theo từng phân khúc (mô hình mở rộng) |

**Thư mục `hinh/`** (`hinh01_...` ... `hinh15_...`)

| Hình | Nội dung |
|---|---|
| 1-3 | Biến định tính: số CPU theo phân khúc, tùy chọn nhúng, tùy chọn nhúng theo phân khúc |
| 4-5 | Boxplot TDP theo phân khúc / tùy chọn nhúng |
| 6-9 | Phân bố TDP, số nhân, xung nhịp, tiến trình |
| 10 | Q-Q plot phần dư ANOVA |
| 11 | Biểu đồ tương tác giữa phân khúc và thế hệ tiến trình |
| 12 | Hồi quy đơn TDP theo số nhân (đường hồi quy, phần dư) |
| 13-14 | Biểu đồ chẩn đoán phần dư mô hình 1 / mô hình 2 |
| 15 | TDP thực tế và TDP dự báo trên tập kiểm tra |

**Số liệu phụ chỉ in ra console** (không lưu thành bảng, được trích trong phần nhận xét của báo cáo): khoảng tin cậy bootstrap, lũy thừa của t-test một mẫu, d của Cohen, kiểm tra giả định ANOVA hai nhân tố, kiểm định χ² độc lập, dự báo cho bốn CPU giả định, độ phủ của khoảng dự báo, so sánh mô hình có tương tác.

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