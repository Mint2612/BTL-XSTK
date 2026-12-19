###############################################################################
#  BTL Xác suất Thống kê (MT2013) - Nhóm 19
#  Đề tài: Phân tích các yếu tố ảnh hưởng đến TDP của vi xử lí Intel
#
#  CẤU TRÚC FILE
#    0. Cấu hình & hàm tiện ích
#    3. Tiền xử lí số liệu
#    4. Thống kê mô tả          -> Bảng 1-10,  Hình 1-9
#    5. Thống kê suy diễn       -> Bảng 11-26, Hình 10-13
#         5.1 Ước lượng khoảng tin cậy & kiểm định một mẫu (t, Wilcoxon, tỉ lệ)
#         5.2 Kiểm định hệ số tương quan (Pearson, Spearman)
#         5.3 ANOVA một nhân tố (TDP ~ Vertical_Segment) + Tukey HSD
#         5.4 Kruskal-Wallis + Wilcoxon cặp (Bonferroni)
#         5.5 So sánh TDP theo Embedded_Options_Available
#         5.6 Hồi quy tuyến tính bội (OLS), VIF, giả định, chọn biến AIC, MAE / RMSE
#         5.7 Mở rộng -> Bảng 27-47, Hình 14-18: kiểm định phương sai (1 mẫu, 2 mẫu), so sánh
#             2 tỉ lệ, ANOVA hai nhân tố, hồi quy đơn, sai số chuẩn bền vững HC3, khoảng dự báo,
#             mô hình có tương tác
#
#  KẾT QUẢ: bảng -> thư mục "bang/" (PNG + CSV), hình -> thư mục "hinh/"
#  CÁCH CHẠY: đặt Intel_CPUs.csv cùng thư mục với code.R (hoặc sửa DATA_PATH),
#             đặt thư mục làm việc là thư mục chứa code.R, rồi source toàn bộ file.
###############################################################################


# ============================== 0. CẤU HÌNH =================================

DATA_PATH <- "archive/Intel_CPUs.csv"  # đường dẫn tương đối tính từ thư mục chứa code.R
ALPHA     <- 0.05               # mức ý nghĩa
SEED      <- 2026               # cố định chia train/test
TRAIN_PCT <- 0.8                # tỉ lệ tập huấn luyện
MU0       <- 65                 # mốc kiểm định một mẫu: TDP trung bình của Desktop (W)
P0        <- 0.5                # mốc kiểm định tỉ lệ CPU có tùy chọn nhúng

dir.create("hinh", showWarnings = FALSE)
dir.create("bang", showWarnings = FALSE)

# Không cần cài thêm thư viện nào: toàn bộ code chỉ dùng R base.

# Biến & nhãn dùng chung
vars   <- c("TDP", "nb_of_Cores", "Processor_Base_Frequency", "Lithography")
labels <- c(TDP = "TDP (W)", nb_of_Cores = "Số nhân",
            Processor_Base_Frequency = "Xung nhịp cơ bản (GHz)",
            Lithography = "Tiến trình (nm)")
short   <- c("TDP", "Số nhân", "Xung nhịp", "Tiến trình")
col_seg <- c("steelblue", "seagreen", "tomato", "goldenrod")  # Desktop, Mobile, Server, Embedded
col_emb <- c("grey60", "steelblue")                           # No, Yes


# ======================== 0.1 HÀM TIỆN ÍCH (dùng chung) ======================
# 
# Vẽ ra khung Plots rồi lưu PNG vào "hinh/"
show_save <- function(file, plot_fn, w = 1600, h = 1200) {
  # Khung Plots nhỏ có thể báo lỗi margin -> bỏ qua hiển thị, vẫn lưu PNG bình thường
  tryCatch(plot_fn(), error = function(e)
    message("Khung Plots quá nhỏ, bỏ qua hiển thị (", file, "); ảnh PNG vẫn được lưu."))
  png(file.path("hinh", file), width = w, height = h, res = 200)
  plot_fn()
  invisible(dev.off())
}

# Xuất data.frame thành ảnh PNG (có tiêu đề "Bảng N. ...") + file CSV cùng tên
save_table <- function(file, df, ten, cex = 1) {
  df <- as.data.frame(df, check.names = FALSE, stringsAsFactors = FALSE)
  write.csv(df, file.path("bang", sub("\\.png$", ".csv", file)),
            row.names = FALSE, fileEncoding = "UTF-8")
  df[] <- lapply(df, as.character)
  nr <- nrow(df); nc <- ncol(df)
  
  # độ rộng cột theo số ký tự dài nhất
  cw <- sapply(seq_len(nc), function(j)
    max(nchar(c(names(df)[j], df[[j]]), type = "width"))) + 3
  W  <- sum(cw); x1 <- cumsum(cw); x0 <- x1 - cw
  w_in <- max(W * 0.105 + 0.4, nchar(ten) * 0.1 + 0.4)
  h_in <- (nr + 1) * 0.36 + 0.9
  
  png(file.path("bang", file), width = w_in * 200, height = h_in * 200, res = 200)
  par(mar = c(0.3, 0.3, 2.6, 0.3))
  plot.new()
  plot.window(xlim = c(0, W), ylim = c(nr + 1, 0), xaxs = "i", yaxs = "i")
  rect(0, 0, W, 1, col = "grey85", border = NA)                       # hàng tiêu đề
  for (j in seq_len(nc)) text((x0[j] + x1[j]) / 2, 0.5, names(df)[j], font = 2, cex = cex)
  for (i in seq_len(nr)) for (j in seq_len(nc))
    text((x0[j] + x1[j]) / 2, i + 0.5, df[i, j], cex = cex)
  segments(0, 0:(nr + 1), W, 0:(nr + 1), col = "grey50")              # kẻ ngang
  segments(c(0, W), 0, c(0, W), nr + 1, col = "grey50")               # viền dọc
  title(main = ten, line = 0.8, cex.main = 1)
  invisible(dev.off())
}

# Ma trận/bảng chéo -> data.frame có cột tên hàng
with_rn <- function(m, ten_cot) {
  d <- data.frame(rownames(m), as.data.frame.matrix(unclass(m)), check.names = FALSE)
  names(d)[1] <- ten_cot
  rownames(d) <- NULL
  d
}

# Định dạng p-value
fmt_p <- function(p) ifelse(p < 0.001, "<0.001", sprintf("%.4f", p))

# Kết luận theo p-value
ket_luan <- function(p, alpha = ALPHA)
  ifelse(p < alpha, "Bác bỏ H0", "Không bác bỏ H0")


# ========================= 3. TIỀN XỬ LÍ SỐ LIỆU ============================

## 3.1 Đọc dữ liệu, thống nhất giá trị trống ("N/A", "NA", "") thành NA
if (!file.exists(DATA_PATH))
  stop("Không tìm thấy file dữ liệu: ", DATA_PATH,
       "\nHãy đặt Intel_CPUs.csv vào thư mục làm việc hoặc sửa DATA_PATH.")
data <- read.csv(DATA_PATH, na.strings = c("N/A", "NA", ""), stringsAsFactors = FALSE)
cat("Số quan trắc ban đầu:", nrow(data), "| số cột:", ncol(data), "\n")

## 3.2 Lọc 6 biến phục vụ đề tài
data <- data[, c("TDP",                          # Y: công suất thiết kế nhiệt
                 "nb_of_Cores",                  # số nhân
                 "Processor_Base_Frequency",     # xung nhịp cơ bản
                 "Vertical_Segment",             # phân khúc
                 "Lithography",                  # tiến trình (nm)
                 "Embedded_Options_Available")]  # tùy chọn nhúng

## 3.3 Xử lí dữ liệu khuyết: xóa dòng thiếu ở BẤT KÌ biến nào trong 6 biến
print(colSums(is.na(data)))                                  # số NA trước xử lí
data <- data[complete.cases(data), ]
print(colSums(is.na(data)))                                  # kiểm tra lại: phải bằng 0

## 3.4 Thống nhất đơn vị và chuyển sang dạng số

# (Tùy chọn) Biểu đồ "dạng chuỗi": thay mọi số bằng '#' để phát hiện đơn vị lẫn lộn
plot_pattern <- function(x, name) {
  p  <- gsub("[0-9]+(\\.[0-9]+)?", "#", trimws(gsub(",", "", as.character(x))))
  tb <- sort(table(p, useNA = "ifany"), decreasing = TRUE)
  par(mar = c(10, 4, 3, 1))
  bp <- barplot(as.vector(tb), names.arg = ifelse(is.na(names(tb)), "NA", names(tb)),
                las = 2, col = "seagreen", main = paste("Dạng chuỗi:", name),
                ylab = "Số lượng", ylim = c(0, max(tb) * 1.15))
  text(bp, as.vector(tb), labels = as.vector(tb), pos = 3, cex = 0.7)
  par(mar = c(5, 4, 4, 2) + 0.1)
}
tryCatch(plot_pattern(data$Processor_Base_Frequency, "Xung nhịp (trước khi đổi đơn vị)"),
         error = function(e) message("Khung Plots quá nhỏ, bỏ qua biểu đồ dạng chuỗi."))

# Lấy số đầu tiên trong chuỗi (tránh nối nhầm các chữ số phía sau đơn vị)
first_num <- function(x) as.numeric(sub("^([0-9.]+).*", "\\1", trimws(as.character(x))))

# Xung nhịp: đổi MHz -> GHz, giữ nguyên GHz
f <- trimws(as.character(data$Processor_Base_Frequency))
data$Processor_Base_Frequency <- ifelse(grepl("MHz", f, ignore.case = TRUE),
                                        first_num(f) / 1000, first_num(f))
# Các biến còn lại: bỏ đơn vị, ép kiểu số
data$Lithography <- first_num(data$Lithography)   # nm
data$TDP         <- first_num(data$TDP)           # W
data$nb_of_Cores <- as.numeric(data$nb_of_Cores)

## 3.5 Chuyển biến định tính sang factor (mức đầu tiên là mức mốc)
data$Vertical_Segment <- factor(data$Vertical_Segment,
                                levels = c("Desktop", "Mobile", "Server", "Embedded"))
data$Embedded_Options_Available <- factor(data$Embedded_Options_Available,
                                          levels = c("No", "Yes"))

# Loại các dòng còn NA sau khi ép kiểu / ép factor (nếu có)
data <- data[complete.cases(data), ]

## 3.6 Kiểm tra lại cấu trúc dữ liệu sạch
str(data)    # kì vọng: khoảng 2159 obs. of 6 variables, không còn NA
cat("Số quan trắc sau tiền xử lí:", nrow(data), "\n")


# ============================ 4. THỐNG KÊ MÔ TẢ ==============================

graphics.off()
par(mar = c(5, 4, 4, 2) + 0.1, mfrow = c(1, 1))

## ---- 4.1 Các hàm tạo bảng ----
freq_table <- function(x, ten_nhom) {                         # tần số + tỉ lệ
  tb <- table(x)
  d  <- data.frame(names(tb), as.vector(tb), round(100 * as.vector(prop.table(tb)), 1))
  names(d) <- c(ten_nhom, "Tần số", "Tỉ lệ (%)")
  d
}

tdp_by <- function(g, ten_nhom) {                             # thống kê TDP theo nhóm
  s <- tapply(data$TDP, g, function(v)
    c(n = length(v), TB = mean(v), TrungVi = median(v), DLC = sd(v), Min = min(v), Max = max(v)))
  d <- data.frame(names(s), round(do.call(rbind, s), 1), row.names = NULL)
  names(d) <- c(ten_nhom, "n", "Trung bình", "Trung vị", "Độ lệch chuẩn", "Min", "Max")
  d
}

skew <- function(x) mean((x - mean(x))^3) / sd(x)^3           # hệ số bất đối xứng

## ---- 4.2 Bảng 1-10 ----
tb2 <- table(data$Vertical_Segment, data$Embedded_Options_Available)

bang1 <- freq_table(data$Vertical_Segment, "Phân khúc")
bang2 <- freq_table(data$Embedded_Options_Available, "Tùy chọn nhúng")
bang3 <- with_rn(tb2, "Phân khúc")
bang4 <- with_rn(round(100 * prop.table(tb2, margin = 1), 1), "Phân khúc")
bang5 <- tdp_by(data$Vertical_Segment, "Phân khúc")
bang6 <- tdp_by(data$Embedded_Options_Available, "Tùy chọn nhúng")

bang7 <- do.call(rbind, lapply(vars, function(v) {
  x <- data[[v]]
  data.frame(Bien = labels[[v]], n = length(x), TB = mean(x), DLC = sd(x), Min = min(x),
             Q1 = quantile(x, 0.25, names = FALSE), TrungVi = median(x),
             Q3 = quantile(x, 0.75, names = FALSE), Max = max(x), BatDoiXung = skew(x))
}))
bang7[, -1] <- round(bang7[, -1], 2)
names(bang7) <- c("Biến", "n", "Trung bình", "Độ lệch chuẩn", "Min", "Q1",
                  "Trung vị", "Q3", "Max", "Bất đối xứng")

cor_p <- cor(data[, vars], method = "pearson")
cor_s <- cor(data[, vars], method = "spearman")
dimnames(cor_p) <- dimnames(cor_s) <- list(short, short)
bang8 <- with_rn(round(cor_p, 3), "")
bang9 <- with_rn(round(cor_s, 3), "")

bang10 <- aggregate(cbind(nb_of_Cores, Processor_Base_Frequency, Lithography) ~ Vertical_Segment,
                    data = data, FUN = mean)
bang10[, -1] <- round(bang10[, -1], 2)
names(bang10) <- c("Phân khúc", "Số nhân", "Xung nhịp (GHz)", "Tiến trình (nm)")

save_table("bang01.png", bang1,  "Bảng 1. Tần số và tỉ lệ số CPU theo phân khúc")
save_table("bang02.png", bang2,  "Bảng 2. Tần số và tỉ lệ số CPU theo tùy chọn nhúng")
save_table("bang03.png", bang3,  "Bảng 3. Số CPU theo phân khúc và tùy chọn nhúng")
save_table("bang04.png", bang4,  "Bảng 4. Tỉ lệ (%) tùy chọn nhúng trong từng phân khúc")
save_table("bang05.png", bang5,  "Bảng 5. Thống kê TDP (W) theo phân khúc")
save_table("bang06.png", bang6,  "Bảng 6. Thống kê TDP (W) theo tùy chọn nhúng")
save_table("bang07.png", bang7,  "Bảng 7. Thống kê mô tả các biến định lượng")
save_table("bang08.png", bang8,  "Bảng 8. Ma trận tương quan Pearson")
save_table("bang09.png", bang9,  "Bảng 9. Ma trận tương quan Spearman")
save_table("bang10.png", bang10, "Bảng 10. Trung bình các biến định lượng X theo phân khúc")

## ---- 4.3 Hình 1-9 ----
# Biểu đồ cột cho biến định tính (kèm số lượng và %)
bar_cat <- function(x, ten, xlab, col) {
  tb <- table(x)
  bp <- barplot(tb, col = col, main = ten, xlab = xlab, ylab = "Số lượng",
                ylim = c(0, max(tb) * 1.2))
  text(bp, tb, labels = paste0(tb, "\n(", round(100 * prop.table(tb), 1), "%)"),
       pos = 3, cex = 0.8)
}

# Histogram cho biến liên tục (kèm đường trung bình và trung vị)
hist_var <- function(v, n_hinh, color) {
  x <- data[[v]]
  hist(x, breaks = "FD", col = color, border = "white",
       main = paste0("Hình ", n_hinh, ". Phân bố ", labels[[v]]),
       xlab = labels[[v]], ylab = "Số lượng")
  abline(v = c(mean(x), median(x)), col = c("red", "darkgreen"), lty = c(1, 2), lwd = 2)
  legend("topright",
         legend = c(sprintf("Trung bình = %.2f", mean(x)), sprintf("Trung vị = %.2f", median(x))),
         col = c("red", "darkgreen"), lty = c(1, 2), lwd = 2, bty = "n")
}

# Biểu đồ cột cho biến rời rạc; nhom = factor đã gộp để gộp giá trị hiếm
bar_discrete <- function(v, n_hinh, color, nhom = NULL) {
  x  <- data[[v]]
  g  <- if (is.null(nhom)) factor(x, levels = sort(unique(x))) else nhom
  tb <- table(g)
  bp <- barplot(tb, col = color, border = NA,
                main = paste0("Hình ", n_hinh, ". Phân bố ", labels[[v]]),
                xlab = if (is.null(nhom)) labels[[v]] else paste0(labels[[v]], " (gộp nhóm)"),
                ylab = "Số lượng", ylim = c(0, max(tb) * 1.25))
  text(bp, tb, labels = tb, pos = 3, cex = 0.8)
  legend("topright",
         legend = c(sprintf("Trung bình = %.2f", mean(x)), sprintf("Trung vị = %.2f", median(x))),
         bty = "n")
}

# Biến định tính: Hình 1-5
show_save("hinh01_phankhuc.png", function()
  bar_cat(data$Vertical_Segment, "Hình 1. Số CPU theo phân khúc", "Phân khúc", col_seg))

show_save("hinh02_tuychonnhung.png", function()
  bar_cat(data$Embedded_Options_Available, "Hình 2. Số CPU theo tùy chọn nhúng",
          "Có tùy chọn nhúng", col_emb))

show_save("hinh03_nhung_theo_phankhuc.png", function()
  barplot(t(prop.table(tb2, margin = 1)), col = col_emb,
          legend.text = c("No", "Yes"), args.legend = list(x = "topright"),
          main = "Hình 3. Tùy chọn nhúng theo phân khúc", xlab = "Phân khúc", ylab = "Tỉ lệ"))

show_save("hinh04_tdp_phankhuc.png", function()
  boxplot(TDP ~ Vertical_Segment, data = data, col = col_seg,
          main = "Hình 4. TDP theo phân khúc", xlab = "Phân khúc", ylab = "TDP (W)"))

show_save("hinh05_tdp_tuychonnhung.png", function()
  boxplot(TDP ~ Embedded_Options_Available, data = data, col = col_emb,
          main = "Hình 5. TDP theo tùy chọn nhúng", xlab = "Có tùy chọn nhúng", ylab = "TDP (W)"))

# Biến định lượng: Hình 6-9
show_save("hinh06_hist_tdp.png", function() hist_var("TDP", 6, "steelblue"))

show_save("hinh07_bar_sonhan.png", function()
  bar_discrete("nb_of_Cores", 7, "seagreen",
               nhom = cut(data$nb_of_Cores, breaks = c(0, 1, 2, 4, 6, 8, 12, 16, Inf),
                          labels = c("1", "2", "3-4", "5-6", "7-8", "9-12", "13-16", "Trên 16"))))

show_save("hinh08_hist_xungnhip.png", function() hist_var("Processor_Base_Frequency", 8, "tomato"))
show_save("hinh09_bar_tientrinh.png", function() bar_discrete("Lithography", 9, "goldenrod"))


# ========================== 5. THỐNG KÊ SUY DIỄN =============================
# Mỗi phương pháp: giả thuyết -> kiểm tra giả định -> kết quả -> kết luận.

## ----------------------------------------------------------------------------
## 5.1 ƯỚC LƯỢNG KHOẢNG TIN CẬY & KIỂM ĐỊNH MỘT MẪU
## ----------------------------------------------------------------------------

# (a) Khoảng tin cậy 95% của TDP trung bình theo phân khúc (Bảng 11)
ci_seg <- do.call(rbind, lapply(levels(data$Vertical_Segment), function(s) {
  x  <- data$TDP[data$Vertical_Segment == s]
  ci <- t.test(x, conf.level = 1 - ALPHA)$conf.int
  data.frame(s, length(x), round(mean(x), 2), round(ci[1], 2), round(ci[2], 2))
}))
names(ci_seg) <- c("Phân khúc", "n", "TDP trung bình (W)", "CI 95% dưới", "CI 95% trên")
save_table("bang11.png", ci_seg, "Bảng 11. Khoảng tin cậy 95% của TDP trung bình theo phân khúc")

# (b) Kiểm định một mẫu cho TDP của Desktop (Bảng 12)
#     H0: mu = MU0   |   H1: mu != MU0
xd <- data$TDP[data$Vertical_Segment == "Desktop"]
t1 <- t.test(xd, mu = MU0)
w1 <- suppressWarnings(wilcox.test(xd, mu = MU0))
bang12 <- data.frame(
  c("t-test một mẫu", "Wilcoxon signed-rank"),
  c(sprintf("t = %.2f (df = %.0f)", t1$statistic, t1$parameter), sprintf("V = %.0f", w1$statistic)),
  c(fmt_p(t1$p.value), fmt_p(w1$p.value)),
  ket_luan(c(t1$p.value, w1$p.value)))
names(bang12) <- c("Kiểm định", "Thống kê", "p-value", "Kết luận (α = 0.05)")
save_table("bang12.png", bang12,
           sprintf("Bảng 12. Kiểm định TDP của Desktop so với mốc %g W (n = %d)", MU0, length(xd)))

# (c) Kiểm định tỉ lệ CPU có tùy chọn nhúng (Bảng 13)
#     H0: p = P0   |   H1: p != P0
n_yes <- sum(data$Embedded_Options_Available == "Yes")
pt <- prop.test(n_yes, nrow(data), p = P0, conf.level = 1 - ALPHA)
bang13 <- data.frame("Tỉ lệ CPU có tùy chọn nhúng", n_yes, nrow(data),
                     round(unname(pt$estimate), 4),
                     sprintf("[%.4f; %.4f]", pt$conf.int[1], pt$conf.int[2]),
                     fmt_p(pt$p.value), ket_luan(pt$p.value))
names(bang13) <- c("Đại lượng", "Số Yes", "n", "Tỉ lệ mẫu", "CI 95%", "p-value", "Kết luận")
save_table("bang13.png", bang13,
           sprintf("Bảng 13. Kiểm định tỉ lệ CPU có tùy chọn nhúng (p0 = %g)", P0))

## ----------------------------------------------------------------------------
## 5.2 KIỂM ĐỊNH HỆ SỐ TƯƠNG QUAN giữa TDP và từng biến X
##     H0: hệ số tương quan = 0   |   H1: hệ số tương quan khác 0
## ----------------------------------------------------------------------------
cr <- do.call(rbind, lapply(vars[-1], function(v) {
  p <- cor.test(data$TDP, data[[v]], method = "pearson")
  s <- suppressWarnings(cor.test(data$TDP, data[[v]], method = "spearman"))
  data.frame(labels[[v]], round(unname(p$estimate), 3), fmt_p(p$p.value),
             round(unname(s$estimate), 3), fmt_p(s$p.value))
}))
names(cr) <- c("Biến X", "r Pearson", "p (Pearson)", "rho Spearman", "p (Spearman)")
save_table("bang14.png", cr, "Bảng 14. Kiểm định hệ số tương quan giữa TDP và các biến X")

## ----------------------------------------------------------------------------
## 5.3 ANOVA MỘT NHÂN TỐ: TDP theo Vertical_Segment
##     H0: TDP trung bình của 4 phân khúc bằng nhau
##     H1: có ít nhất một cặp phân khúc có TDP trung bình khác nhau
## ----------------------------------------------------------------------------
fit_aov <- aov(TDP ~ Vertical_Segment, data = data)
res_aov <- residuals(fit_aov)

# Bảng ANOVA (Bảng 15)
a <- summary(fit_aov)[[1]]
bang15 <- data.frame(
  c("Giữa các nhóm (Phân khúc)", "Trong nội bộ nhóm (Phần dư)"),
  a$Df, round(a$`Sum Sq`, 1), round(a$`Mean Sq`, 1),
  c(round(a$`F value`[1], 2), ""), c(fmt_p(a$`Pr(>F)`[1]), ""))
names(bang15) <- c("Nguồn biến thiên", "Bậc tự do", "Tổng bình phương",
                   "Bình phương TB", "F", "p-value")
save_table("bang15.png", bang15, "Bảng 15. Bảng ANOVA một nhân tố: TDP theo phân khúc")

# Kiểm tra giả định (Bảng 16)
sw  <- shapiro.test(res_aov)                                  # chuẩn của phần dư (n < 5000)
bt  <- bartlett.test(TDP ~ Vertical_Segment, data = data)     # đồng nhất phương sai
# Levene (Brown-Forsythe): ANOVA trên |TDP - trung vị nhóm|
z   <- abs(data$TDP - ave(data$TDP, data$Vertical_Segment, FUN = median))
lev <- anova(lm(z ~ data$Vertical_Segment))
bang16 <- data.frame(
  c("Shapiro-Wilk (phần dư chuẩn)", "Bartlett (đồng nhất phương sai)",
    "Levene (đồng nhất phương sai)"),
  c(sprintf("W = %.4f", sw$statistic), sprintf("K² = %.2f", bt$statistic),
    sprintf("F = %.2f", lev$`F value`[1])),
  c(fmt_p(sw$p.value), fmt_p(bt$p.value), fmt_p(lev$`Pr(>F)`[1])),
  ket_luan(c(sw$p.value, bt$p.value, lev$`Pr(>F)`[1])))
names(bang16) <- c("Kiểm định", "Thống kê", "p-value", "Kết luận (α = 0.05)")
save_table("bang16.png", bang16, "Bảng 16. Kiểm tra giả định của ANOVA")

# Q-Q plot phần dư (Hình 10)
show_save("hinh10_qq_anova.png", function() {
  qqnorm(res_aov, main = "Q-Q plot phần dư ANOVA", pch = 20, col = "steelblue")
  qqline(res_aov, col = "red", lwd = 2)
})

# So sánh bội Tukey HSD (Bảng 17)
tk <- TukeyHSD(fit_aov)$Vertical_Segment
bang17 <- data.frame(rownames(tk), round(tk[, c("diff", "lwr", "upr")], 2),
                     fmt_p(tk[, "p adj"]), ket_luan(tk[, "p adj"]), row.names = NULL)
names(bang17) <- c("Cặp phân khúc", "Chênh lệch TB", "Cận dưới 95%", "Cận trên 95%",
                   "p hiệu chỉnh", "Kết luận")
save_table("bang17.png", bang17, "Bảng 17. So sánh bội Tukey HSD của TDP giữa các phân khúc")

## ----------------------------------------------------------------------------
## 5.4 KRUSKAL-WALLIS (phi tham số, thay thế ANOVA khi vi phạm giả định)
##     H0: phân phối TDP của 4 phân khúc như nhau
## ----------------------------------------------------------------------------
kw   <- kruskal.test(TDP ~ Vertical_Segment, data = data)
eps2 <- unname(kw$statistic) / (nrow(data) - 1)               # cỡ ảnh hưởng epsilon²
bang18 <- data.frame("TDP ~ Vertical_Segment",
                     round(unname(kw$statistic), 2), unname(kw$parameter),
                     fmt_p(kw$p.value), round(eps2, 3), ket_luan(kw$p.value))
names(bang18) <- c("Mô hình", "H", "Bậc tự do", "p-value", "Cỡ ảnh hưởng ε²", "Kết luận")
save_table("bang18.png", bang18, "Bảng 18. Kiểm định Kruskal-Wallis: TDP theo phân khúc")

# Wilcoxon từng cặp, hiệu chỉnh Bonferroni (Bảng 19)
pw <- suppressWarnings(
  pairwise.wilcox.test(data$TDP, data$Vertical_Segment, p.adjust.method = "bonferroni")$p.value)
pw_chr <- matrix(ifelse(is.na(pw), "-", fmt_p(pw)), nrow = nrow(pw), dimnames = dimnames(pw))
bang19 <- with_rn(pw_chr, "Phân khúc")
save_table("bang19.png", bang19, "Bảng 19. p-value Wilcoxon từng cặp phân khúc (Bonferroni)")

## ----------------------------------------------------------------------------
## 5.5 SO SÁNH TDP THEO Embedded_Options_Available (2 nhóm: No / Yes)
##     H0: TDP trung bình (hoặc phân phối) của 2 nhóm như nhau
## ----------------------------------------------------------------------------
tt <- t.test(TDP ~ Embedded_Options_Available, data = data)   # Welch (không giả định phương sai bằng nhau)
wt <- suppressWarnings(wilcox.test(TDP ~ Embedded_Options_Available, data = data))
bang20 <- data.frame(
  c("t-test Welch", "Wilcoxon rank-sum"),
  c(sprintf("t = %.2f (df = %.0f)", tt$statistic, tt$parameter), sprintf("W = %.0f", wt$statistic)),
  c(fmt_p(tt$p.value), fmt_p(wt$p.value)),
  ket_luan(c(tt$p.value, wt$p.value)))
names(bang20) <- c("Kiểm định", "Thống kê", "p-value", "Kết luận (α = 0.05)")
save_table("bang20.png", bang20, "Bảng 20. So sánh TDP giữa nhóm No và Yes (tùy chọn nhúng)")

## ----------------------------------------------------------------------------
## 5.6 HỒI QUY TUYẾN TÍNH BỘI (OLS)
##     Mô hình 1: TDP        ~ các biến X
##     Mô hình 2: log(TDP)   ~ các biến X   (giảm lệch phải, ổn định phương sai)
## ----------------------------------------------------------------------------

# --- Chia tập huấn luyện / kiểm tra ---
set.seed(SEED)
idx   <- sample(nrow(data), size = round(TRAIN_PCT * nrow(data)))
train <- data[idx, ]
test  <- data[-idx, ]

fml1 <- TDP ~ nb_of_Cores + Processor_Base_Frequency + Lithography +
  Vertical_Segment + Embedded_Options_Available
fml2 <- update(fml1, log(TDP) ~ .)

m1 <- lm(fml1, data = train)
m2 <- lm(fml2, data = train)

# --- Bảng hệ số mô hình 1 (Bảng 21) ---
sm1 <- summary(m1)
ci1 <- confint(m1)
bang21 <- data.frame(rownames(sm1$coefficients),
                     round(sm1$coefficients[, "Estimate"], 3),
                     round(sm1$coefficients[, "Std. Error"], 3),
                     round(sm1$coefficients[, "t value"], 2),
                     fmt_p(sm1$coefficients[, "Pr(>|t|)"]),
                     round(ci1[, 1], 3), round(ci1[, 2], 3), row.names = NULL)
names(bang21) <- c("Hệ số", "Ước lượng", "Sai số chuẩn", "t", "p-value",
                   "CI 95% dưới", "CI 95% trên")
save_table("bang21.png", bang21, "Bảng 21. Hệ số hồi quy mô hình 1 (biến phụ thuộc TDP)", cex = 0.9)

# --- Độ phù hợp của hai mô hình (Bảng 22) ---
fit_stat <- function(m, ten) {
  s <- summary(m); fs <- s$fstatistic
  data.frame(ten, round(s$r.squared, 4), round(s$adj.r.squared, 4),
             round(fs[["value"]], 1), fmt_p(pf(fs[["value"]], fs[["numdf"]], fs[["dendf"]],
                                               lower.tail = FALSE)),
             round(s$sigma, 3))
}
bang22 <- rbind(fit_stat(m1, "Mô hình 1: TDP"), fit_stat(m2, "Mô hình 2: log(TDP)"))
names(bang22) <- c("Mô hình", "R²", "R² hiệu chỉnh", "F", "p-value (F)", "Sai số chuẩn phần dư")
save_table("bang22.png", bang22, "Bảng 22. Độ phù hợp của các mô hình hồi quy (tập huấn luyện)")

# --- Đa cộng tuyến: VIF (Bảng 23). Với biến factor, dùng GVIF^(1/(2*Df)) ---
#      GVIF = det(R_term) * det(R_còn lại) / det(R_tất cả), R = ma trận tương quan các cột X
#      Lưu ý: Vertical_Segment = "Embedded" có thể trùng phần lớn với Embedded_Options = "Yes"
#      (xem Bảng 3, 4) -> đây là nguồn cộng tuyến cần bàn trong báo cáo.
mm   <- model.matrix(m1)
X    <- mm[, -1]
R    <- cor(X)
asg  <- attr(mm, "assign")[-1]                      # cột X thuộc biến nào
tlab <- attr(terms(m1), "term.labels")
vf <- t(sapply(seq_along(tlab), function(k) {
  i <- which(asg == k)
  g <- det(R[i, i, drop = FALSE]) * det(R[-i, -i, drop = FALSE]) / det(R)
  c(GVIF = g, Df = length(i), Adj = g^(1 / (2 * length(i))))
}))
rownames(vf) <- tlab
bang23 <- data.frame(rownames(vf), round(vf[, "GVIF"], 2), vf[, "Df"],
                     round(vf[, "Adj"], 2),
                     ifelse(vf[, "Adj"]^2 < 5, "Thấp", "Cần xem xét"),
                     row.names = NULL)
names(bang23) <- c("Biến", "GVIF", "Df", "GVIF^(1/(2·Df))", "Mức cộng tuyến")
save_table("bang23.png", bang23, "Bảng 23. Hệ số VIF của mô hình 1")

# --- Kiểm định giả định hồi quy (Bảng 24) ---
#     Shapiro-Wilk (phần dư chuẩn; lấy mẫu con nếu n > 5000),
#     Breusch-Pagan dạng Koenker (phương sai sai số không đổi),
#     số điểm ảnh hưởng theo khoảng cách Cook > 4/n
chk <- function(m, ten) {
  r  <- residuals(m)
  rr <- if (length(r) > 5000) sample(r, 5000) else r
  sw <- shapiro.test(rr)
  Xm <- model.matrix(m)[, -1]
  bp_stat <- length(r) * summary(lm(r^2 ~ Xm))$r.squared
  bp_p    <- pchisq(bp_stat, df = ncol(Xm), lower.tail = FALSE)
  data.frame(ten, fmt_p(sw$p.value), fmt_p(bp_p),
             sum(cooks.distance(m) > 4 / length(r)))
}
bang24 <- rbind(chk(m1, "Mô hình 1: TDP"), chk(m2, "Mô hình 2: log(TDP)"))
names(bang24) <- c("Mô hình", "p Shapiro-Wilk", "p Breusch-Pagan", "Số điểm Cook > 4/n")
save_table("bang24.png", bang24, "Bảng 24. Kiểm tra giả định của mô hình hồi quy")

# --- Chọn biến theo AIC cho mô hình 2 (Bảng 25) ---
m2_step <- step(m2, trace = 0)
bien_goc  <- attr(terms(m2), "term.labels")
bien_giu  <- attr(terms(m2_step), "term.labels")
bang25 <- data.frame(bien_goc,
                     ifelse(bien_goc %in% bien_giu, "Giữ lại", "Loại bỏ"),
                     row.names = NULL)
names(bang25) <- c("Biến", "Kết quả chọn biến (AIC)")
save_table("bang25.png", bang25,
           sprintf("Bảng 25. Chọn biến theo AIC cho mô hình 2 (AIC: %.1f -> %.1f)",
                   AIC(m2), AIC(m2_step)))

# --- Biểu đồ chẩn đoán phần dư (Hình 11, 12) ---
diag_plot <- function(model, title_text) {
  op <- par(mfrow = c(2, 2), oma = c(0, 0, 3.5, 0), mar = c(4, 4, 2, 1))
  on.exit(par(op))
  plot(model, which = 1:4, sub.caption = "")
  mtext(title_text, outer = TRUE, cex = 1.2, font = 2, line = 1)
}
show_save("hinh11_chandoan_m1.png", function()
  diag_plot(m1, "Chẩn đoán phần dư\nMô hình 1 (TDP)"))

show_save("hinh12_chandoan_m2.png", function()
  diag_plot(m2, "Chẩn đoán phần dư\nMô hình 2 (log TDP)"))

# --- Đánh giá dự báo trên tập kiểm tra: MAE, RMSE (Bảng 26) ---
pred1 <- predict(m1, newdata = test)
smear <- mean(exp(residuals(m2)))                             # hệ số hiệu chỉnh khi lấy exp()
pred2 <- exp(predict(m2, newdata = test)) * smear             # đưa về đơn vị Watt
pred1 <- pmax(pred1, 0)                                       # TDP không âm

metrics <- function(y, yhat)
  c(MAE  = mean(abs(y - yhat)),
    RMSE = sqrt(mean((y - yhat)^2)),
    R2   = 1 - sum((y - yhat)^2) / sum((y - mean(y))^2))

mt1 <- metrics(test$TDP, pred1)
mt2 <- metrics(test$TDP, pred2)
bang26 <- data.frame(c("Mô hình 1: TDP", "Mô hình 2: log(TDP)"),
                     round(c(mt1["MAE"],  mt2["MAE"]), 2),
                     round(c(mt1["RMSE"], mt2["RMSE"]), 2),
                     round(c(mt1["R2"],   mt2["R2"]), 4))
names(bang26) <- c("Mô hình", "MAE (W)", "RMSE (W)", "R² (tập kiểm tra)")
save_table("bang26.png", bang26,
           sprintf("Bảng 26. So sánh sai số dự báo trên tập kiểm tra (n = %d)", nrow(test)))

# --- Thực tế vs dự báo (Hình 13) ---
show_save("hinh13_thucte_dubao.png", function() {
  op <- par(mfrow = c(1, 2), mar = c(4, 4, 2, 1), oma = c(0, 0, 2.5, 0)); on.exit(par(op))
  lim <- range(test$TDP, pred1, pred2)
  plot(test$TDP, pred1, pch = 20, col = "steelblue", xlim = lim, ylim = lim,
       xlab = "TDP thực tế (W)", ylab = "TDP dự báo (W)", main = "Mô hình 1")
  abline(0, 1, col = "red", lwd = 2)
  plot(test$TDP, pred2, pch = 20, col = "seagreen", xlim = lim, ylim = lim,
       xlab = "TDP thực tế (W)", ylab = "TDP dự báo (W)", main = "Mô hình 2 (log)")
  abline(0, 1, col = "red", lwd = 2)
  mtext("TDP thực tế và TDP dự báo trên tập kiểm tra", outer = TRUE, font = 2)
})

## ============================================================================
## 5.7 PHẦN MỞ RỘNG CỦA THỐNG KÊ SUY DIỄN (Bảng 27-47, Hình 14-18 trong code)
##     Bổ sung các nội dung theo đề cương: kiểm định phương sai (1 mẫu, 2 mẫu),
##     so sánh hai tỉ lệ, ANOVA hai nhân tố, hồi quy đơn; cùng các phân tích
##     đánh giá thêm cho hồi quy bội (sai số chuẩn bền vững, khoảng dự báo, tương tác).
## ============================================================================

kurt <- function(x) mean((x - mean(x))^4) / sd(x)^4          # độ nhọn (phân phối chuẩn = 3)
seg  <- levels(data$Vertical_Segment)
dsz  <- function(d) ifelse(abs(d) < 0.2, "Rất nhỏ", ifelse(abs(d) < 0.5, "Nhỏ",
                    ifelse(abs(d) < 0.8, "Trung bình", "Lớn")))

## ---- 5.7.1 Bổ sung cho ước lượng khoảng và kiểm định một mẫu ----------------
# (a) So sánh khoảng tin cậy t với khoảng bootstrap phân vị (B = 5000)  -> Bảng 27
set.seed(SEED)
ci_bs <- do.call(rbind, lapply(seg, function(s) {
  x  <- data$TDP[data$Vertical_Segment == s]
  ci <- t.test(x, conf.level = 1 - ALPHA)$conf.int
  bs <- replicate(5000, mean(sample(x, replace = TRUE)))
  q  <- quantile(bs, c(ALPHA / 2, 1 - ALPHA / 2), names = FALSE)
  data.frame(s, length(x), round(mean(x), 2),
             sprintf("[%.2f; %.2f]", ci[1], ci[2]), sprintf("[%.2f; %.2f]", q[1], q[2]),
             round((q[2] - q[1]) - (ci[2] - ci[1]), 2))
}))
names(ci_bs) <- c("Phân khúc", "n", "TDP trung bình (W)", "CI t 95%", "CI bootstrap 95%",
                  "Chênh lệch độ rộng (W)")
save_table("bang27.png", ci_bs, "Bảng 27. Khoảng tin cậy t và khoảng bootstrap của TDP trung bình")

show_save("hinh14_ci_phankhuc.png", function() {
  m <- ci_seg[["TDP trung bình (W)"]]; lo <- ci_seg[["CI 95% dưới"]]; hi <- ci_seg[["CI 95% trên"]]
  xs <- seq_along(m)
  plot(xs, m, ylim = c(min(lo) - 6, max(hi) + 8), xlim = c(0.5, 4.5), xaxt = "n", pch = 19,
       cex = 1.5, col = col_seg, xlab = "Phân khúc", ylab = "TDP trung bình (W)",
       main = "Khoảng tin cậy 95% của TDP trung bình theo phân khúc")
  axis(1, at = xs, labels = ci_seg[["Phân khúc"]])
  arrows(xs, lo, xs, hi, angle = 90, code = 3, length = 0.09, lwd = 2.5, col = col_seg)
  text(xs + 0.12, m, sprintf("%.1f", m), pos = 4, cex = 0.9)
  abline(h = MU0, lty = 2, col = "grey40"); text(0.5, MU0, "mốc 65 W", adj = c(0, -0.6), cex = 0.9, col = "grey30")
}, w = 1600, h = 1100)

# (b) Lũy thừa của kiểm định t một mẫu (TDP Desktop so với 65 W)           -> Bảng 28
sd_d <- sd(xd); n_d <- length(xd)
mde  <- power.t.test(n = n_d, sd = sd_d, power = 0.8, sig.level = ALPHA, type = "one.sample")$delta
dl   <- c(2, mde, 5, 10)
pwr  <- sapply(dl, function(d) power.t.test(n = n_d, delta = d, sd = sd_d, sig.level = ALPHA,
                                            type = "one.sample")$power)
bang28 <- data.frame(round(dl, 2), round(dl / sd_d, 3), round(pwr, 3))
names(bang28) <- c("Độ lệch Δ so với 65 W (W)", "Cỡ ảnh hưởng d = Δ/s", "Lũy thừa kiểm định")
save_table("bang28.png", bang28,
           sprintf("Bảng 28. Lũy thừa của t-test một mẫu (n = %d, s = %.2f W)", n_d, sd_d))

# (c) Kiểm định phương sai một mẫu (chi bình phương)                        -> Bảng 29
#     H0: sigma = SIGMA0   |   H1: sigma != SIGMA0
SIGMA0 <- 30
bang29 <- do.call(rbind, lapply(seg, function(s) {
  x  <- data$TDP[data$Vertical_Segment == s]; n <- length(x)
  st <- (n - 1) * var(x) / SIGMA0^2
  p  <- 2 * min(pchisq(st, n - 1), pchisq(st, n - 1, lower.tail = FALSE))
  ci <- sqrt((n - 1) * var(x) / qchisq(c(1 - ALPHA / 2, ALPHA / 2), n - 1))
  data.frame(s, n, round(sd(x), 2), round(kurt(x), 2), round(st, 1), n - 1, fmt_p(p),
             sprintf("[%.2f; %.2f]", ci[1], ci[2]), ket_luan(p))
}))
names(bang29) <- c("Phân khúc", "n", "s (W)", "Độ nhọn", "χ²", "Bậc tự do", "p-value",
                   "CI 95% của σ (W)", "Kết luận (α = 0.05)")
save_table("bang29.png", bang29,
           sprintf("Bảng 29. Kiểm định phương sai một mẫu: H0: σ = %g W", SIGMA0), cex = 0.9)

## ---- 5.7.2 Tương quan: khoảng tin cậy và tương quan riêng phần ---------------
#     Tương quan riêng phần của TDP với X, loại ảnh hưởng của hai biến định lượng còn lại
bang30 <- do.call(rbind, lapply(vars[-1], function(v) {
  p   <- cor.test(data$TDP, data[[v]])
  oth <- setdiff(vars[-1], v)
  ry  <- residuals(lm(reformulate(oth, "TDP"), data = data))
  rx  <- residuals(lm(reformulate(oth, v), data = data))
  rp  <- cor(ry, rx); n <- nrow(data)
  tp  <- rp * sqrt((n - 2 - length(oth)) / (1 - rp^2))
  pp  <- 2 * pt(-abs(tp), n - 2 - length(oth))
  data.frame(labels[[v]], round(unname(p$estimate), 3),
             sprintf("[%.3f; %.3f]", p$conf.int[1], p$conf.int[2]),
             round(rp, 3), fmt_p(pp))
}))
names(bang30) <- c("Biến X", "r Pearson", "CI 95% của r", "r riêng phần", "p (riêng phần)")
save_table("bang30.png", bang30, "Bảng 30. Tương quan Pearson (CI 95%) và tương quan riêng phần với TDP")

show_save("hinh15_phantan_tdp.png", function() {
  op <- par(mfrow = c(1, 3), mar = c(4.5, 4.5, 2.5, 1), cex = 1.35); on.exit(par(op))
  for (v in vars[-1]) {
    plot(data[[v]], data$TDP, pch = 20, col = adjustcolor("steelblue", 0.35),
         xlab = labels[[v]], ylab = "TDP (W)", main = labels[[v]], cex.main = 0.9)
    lines(lowess(data[[v]], data$TDP), col = "red", lwd = 2)
    abline(lm(data$TDP ~ data[[v]]), col = "darkgreen", lwd = 2, lty = 2)
  }
  legend("topright", legend = c("Đường lowess", "Đường hồi quy"), col = c("red", "darkgreen"),
         lty = c(1, 2), lwd = 2, bty = "n", cex = 0.75)
}, w = 2200, h = 900)

## ---- 5.7.3 ANOVA: biểu đồ Tukey và ANOVA hai nhân tố -------------------------
show_save("hinh16_tukey.png", function() {
  op <- par(mar = c(4.5, 9, 3, 1)); on.exit(par(op))
  yv <- nrow(tk):1
  plot(range(tk[, c("lwr", "upr")]), c(0.5, nrow(tk) + 0.5), type = "n", yaxt = "n",
       xlab = "Chênh lệch TDP trung bình (W)", ylab = "",
       main = "Khoảng tin cậy đồng thời 95% (Tukey HSD)")
  axis(2, at = yv, labels = rownames(tk), las = 1)
  abline(h = yv, col = "grey90"); abline(v = 0, lty = 2, col = "red", lwd = 2)
  segments(tk[, "lwr"], yv, tk[, "upr"], yv, lwd = 3, col = "steelblue")
  points(tk[, "diff"], yv, pch = 19, col = "steelblue", cex = 1.3)
}, w = 1600, h = 1000)

# Nhân tố B: thế hệ tiến trình sản xuất (2 mức)
d2 <- data
d2$Tien_trinh <- factor(ifelse(d2$Lithography <= 22, "≤ 22 nm", "> 22 nm"),
                        levels = c("≤ 22 nm", "> 22 nm"))
lv_t <- levels(d2$Tien_trinh)

# Bảng thống kê theo ô (Bảng 31)
cl <- expand.grid(Tien_trinh = lv_t, Vertical_Segment = seg, stringsAsFactors = FALSE)
bang31 <- do.call(rbind, lapply(seq_len(nrow(cl)), function(i) {
  v <- d2$TDP[d2$Vertical_Segment == cl$Vertical_Segment[i] & d2$Tien_trinh == cl$Tien_trinh[i]]
  data.frame(cl$Vertical_Segment[i], cl$Tien_trinh[i], length(v), round(mean(v), 2), round(sd(v), 2))
}))
names(bang31) <- c("Phân khúc", "Tiến trình", "n", "TDP trung bình (W)", "Độ lệch chuẩn (W)")
save_table("bang31.png", bang31, "Bảng 31. Thống kê TDP theo phân khúc và thế hệ tiến trình")

# Biểu đồ tương tác (Hình 17)
mm <- tapply(d2$TDP, list(d2$Tien_trinh, d2$Vertical_Segment), mean)
se <- tapply(d2$TDP, list(d2$Tien_trinh, d2$Vertical_Segment), function(v) sd(v) / sqrt(length(v)))
show_save("hinh17_tuongtac.png", function() {
  xs <- 1:4; cols <- c("firebrick", "royalblue"); off <- c(-0.05, 0.05)
  plot(NA, xlim = c(0.7, 4.3), ylim = range(c(mm - 1.96 * se, mm + 1.96 * se)) + c(-4, 4),
       xaxt = "n", xlab = "Phân khúc", ylab = "TDP trung bình (W)",
       main = "Tương tác giữa phân khúc và thế hệ tiến trình")
  axis(1, at = xs, labels = seg)
  for (k in 1:2) {
    lines(xs + off[k], mm[k, ], type = "b", pch = c(19, 17)[k], col = cols[k], lwd = 2, cex = 1.3)
    arrows(xs + off[k], mm[k, ] - 1.96 * se[k, ], xs + off[k], mm[k, ] + 1.96 * se[k, ],
           angle = 90, code = 3, length = 0.06, col = cols[k], lwd = 1.5)
  }
  legend("topright", legend = lv_t, col = cols, pch = c(19, 17), lwd = 2, bty = "n",
         title = "Tiến trình")
}, w = 1600, h = 1100)

# ANOVA hai nhân tố, tổng bình phương loại III (mã hóa contr.sum) (Bảng 32)
op_ct <- options(contrasts = c("contr.sum", "contr.poly"))
scp   <- ~ Vertical_Segment + Tien_trinh + Vertical_Segment:Tien_trinh
f2    <- lm(TDP ~ Vertical_Segment * Tien_trinh, data = d2)
d3    <- drop1(f2, scope = scp, test = "F")
pv3   <- function(y) {                       # p-value loại III cho biến phụ thuộc y
  f <- lm(y ~ Vertical_Segment * Tien_trinh, data = d2)
  drop1(f, scope = scp, test = "F")$"Pr(>F)"[-1]
}
p_raw <- d3$"Pr(>F)"[-1]; p_log <- pv3(log(d2$TDP)); p_rank <- pv3(rank(d2$TDP))
options(op_ct)

rss2 <- sum(residuals(f2)^2); df2 <- df.residual(f2)
ss3  <- d3$"Sum of Sq"[-1]; dd3 <- d3$Df[-1]
bang32 <- data.frame(
  c("Phân khúc (A)", "Tiến trình (B)", "Tương tác A × B", "Phần dư"),
  c(dd3, df2), round(c(ss3, rss2), 1), round(c(ss3 / dd3, rss2 / df2), 1),
  c(round(d3$"F value"[-1], 2), ""), c(fmt_p(p_raw), ""),
  c(round(ss3 / (ss3 + rss2), 4), ""))
names(bang32) <- c("Nguồn biến thiên", "Bậc tự do", "Tổng bình phương", "Bình phương TB",
                   "F", "p-value", "η² riêng phần")
save_table("bang32.png", bang32, "Bảng 32. ANOVA hai nhân tố (tổng bình phương loại III): TDP theo phân khúc và tiến trình")

# Kiểm tra giả định (Bảng 33)
sw2  <- shapiro.test(residuals(f2))
z2   <- abs(d2$TDP - ave(d2$TDP, interaction(d2$Vertical_Segment, d2$Tien_trinh), FUN = median))
lev2 <- anova(lm(z2 ~ interaction(d2$Vertical_Segment, d2$Tien_trinh)))
bang33 <- data.frame(c("Shapiro-Wilk (phần dư chuẩn)", "Levene (đồng nhất phương sai, 8 ô)"),
                     c(sprintf("W = %.4f", sw2$statistic), sprintf("F = %.2f", lev2$`F value`[1])),
                     fmt_p(c(sw2$p.value, lev2$`Pr(>F)`[1])),
                     ket_luan(c(sw2$p.value, lev2$`Pr(>F)`[1])))
names(bang33) <- c("Kiểm định", "Thống kê", "p-value", "Kết luận (α = 0.05)")
save_table("bang33.png", bang33, "Bảng 33. Kiểm tra giả định của ANOVA hai nhân tố")

# Độ bền kết luận: TDP, log(TDP), hạng của TDP (Bảng 34)
bang34 <- data.frame(c("Phân khúc (A)", "Tiến trình (B)", "Tương tác A × B"),
                     fmt_p(p_raw), fmt_p(p_log), fmt_p(p_rank),
                     ifelse((p_raw < ALPHA) == (p_log < ALPHA) & (p_log < ALPHA) == (p_rank < ALPHA),
                            "Nhất quán", "Không nhất quán"))
names(bang34) <- c("Hiệu ứng", "p (TDP)", "p (log TDP)", "p (hạng của TDP)", "Kết luận qua 3 cách")
save_table("bang34.png", bang34, "Bảng 34. Kiểm tra độ bền của kết luận ANOVA hai nhân tố")

# Hiệu ứng đơn giản của tiến trình trong từng phân khúc (Bảng 35)
bang35 <- do.call(rbind, lapply(seg, function(s) {
  d <- d2[d2$Vertical_Segment == s, ]; r <- t.test(TDP ~ Tien_trinh, data = d)
  data.frame(s, round(r$estimate[[1]], 2), round(r$estimate[[2]], 2),
             round(r$estimate[[1]] - r$estimate[[2]], 2),
             sprintf("[%.2f; %.2f]", r$conf.int[1], r$conf.int[2]), r$p.value)
}))
bang35$padj <- p.adjust(bang35[[6]], "bonferroni")
bang35 <- data.frame(bang35[[1]], bang35[[2]], bang35[[3]], bang35[[4]], bang35[[5]],
                     fmt_p(bang35[[6]]), fmt_p(bang35$padj), ket_luan(bang35$padj))
names(bang35) <- c("Phân khúc", "TB (≤ 22 nm)", "TB (> 22 nm)", "Chênh lệch (≤ - >)", "CI 95%",
                   "p (Welch)", "p hiệu chỉnh", "Kết luận (α = 0.05)")
save_table("bang35.png", bang35, "Bảng 35. Hiệu ứng đơn giản của tiến trình trong từng phân khúc (Bonferroni)", cex = 0.9)

## ---- 5.7.4 Kruskal-Wallis: ước lượng Hodges-Lehmann cho từng cặp ----------------
prs <- list(c("Mobile", "Desktop"), c("Server", "Desktop"), c("Embedded", "Desktop"),
            c("Server", "Mobile"), c("Embedded", "Mobile"), c("Embedded", "Server"))
bang36 <- do.call(rbind, lapply(prs, function(p) {
  a <- data$TDP[data$Vertical_Segment == p[1]]; b <- data$TDP[data$Vertical_Segment == p[2]]
  r <- suppressWarnings(wilcox.test(a, b, conf.int = TRUE))
  data.frame(paste(p, collapse = "-"), round(mean(a) - mean(b), 2), round(unname(r$estimate), 2),
             sprintf("[%.2f; %.2f]", r$conf.int[1], r$conf.int[2]),
             ifelse(r$conf.int[1] > 0 | r$conf.int[2] < 0, "Khác 0", "Chứa 0"))
}))
names(bang36) <- c("Cặp phân khúc", "Chênh lệch TB", "Ước lượng Hodges-Lehmann (W)",
                   "CI 95% (Hodges-Lehmann)", "Kết luận")
save_table("bang36.png", bang36, "Bảng 36. Ước lượng Hodges-Lehmann cho chênh lệch TDP giữa các phân khúc")

## ---- 5.7.5 So sánh hai nhóm: cỡ ảnh hưởng, phương sai, tỉ lệ --------------------
a_no <- data$TDP[data$Embedded_Options_Available == "No"]
a_ye <- data$TDP[data$Embedded_Options_Available == "Yes"]
sp   <- sqrt(((length(a_no) - 1) * var(a_no) + (length(a_ye) - 1) * var(a_ye)) /
             (length(a_no) + length(a_ye) - 2))
d_ne <- (mean(a_no) - mean(a_ye)) / sp
ci_ne <- t.test(a_no, a_ye)$conf.int
d_65 <- (mean(xd) - MU0) / sd(xd); ci_65 <- t.test(xd, mu = MU0)$conf.int - MU0   # CI của hiệu (mean - MU0)
bang37 <- data.frame(c("TDP: No - Yes (tùy chọn nhúng)", "TDP Desktop - 65 W"),
                     round(c(mean(a_no) - mean(a_ye), mean(xd) - MU0), 2),
                     c(sprintf("[%.2f; %.2f]", ci_ne[1], ci_ne[2]),
                       sprintf("[%.2f; %.2f]", ci_65[1], ci_65[2])),
                     round(c(d_ne, d_65), 3), dsz(c(d_ne, d_65)))
names(bang37) <- c("Phép so sánh", "Chênh lệch TB (W)", "CI 95%", "d của Cohen", "Mức độ")
save_table("bang37.png", bang37, "Bảng 37. Cỡ ảnh hưởng (d của Cohen) của các so sánh trung bình")

# F-test so sánh hai phương sai (+ Levene hai mẫu)                           -> Bảng 38
lev_pair <- function(a, b) {
  y <- c(a, b); g <- rep(1:2, c(length(a), length(b)))
  z <- abs(y - ave(y, g, FUN = median)); anova(lm(z ~ factor(g)))$"Pr(>F)"[1]
}
vt <- function(a, b, ten) {
  r <- var.test(a, b)
  data.frame(ten, round(unname(r$statistic), 3), sprintf("[%.3f; %.3f]", r$conf.int[1], r$conf.int[2]),
             r$p.value, lev_pair(a, b))
}
v_all <- rbind(vt(a_no, a_ye, "No / Yes (tùy chọn nhúng)"),
               do.call(rbind, lapply(prs, function(p)
                 vt(data$TDP[data$Vertical_Segment == p[1]], data$TDP[data$Vertical_Segment == p[2]],
                    paste(p, collapse = " / ")))))
padj_v <- c(NA, p.adjust(v_all[[4]][-1], "bonferroni"))
bang38 <- data.frame(v_all[[1]], v_all[[2]], v_all[[3]], fmt_p(v_all[[4]]),
                     ifelse(is.na(padj_v), "-", fmt_p(padj_v)), fmt_p(v_all[[5]]),
                     ket_luan(ifelse(is.na(padj_v), v_all[[4]], padj_v)))
names(bang38) <- c("Cặp so sánh", "F = s₁²/s₂²", "CI 95% của tỉ số", "p (F-test)",
                   "p hiệu chỉnh (Bonferroni)", "p (Levene)", "Kết luận (α = 0.05)")
save_table("bang38.png", bang38, "Bảng 38. So sánh phương sai hai mẫu: F-test và Levene", cex = 0.85)

# So sánh hai tỉ lệ tùy chọn nhúng giữa các phân khúc (Bảng 39)
tb_s <- table(data$Vertical_Segment, data$Embedded_Options_Available)
prs3 <- list(c("Mobile", "Desktop"), c("Server", "Desktop"), c("Server", "Mobile"))
pr_l <- lapply(prs3, function(p) {
  r <- prop.test(tb_s[p, "Yes"], rowSums(tb_s[p, ]), conf.level = 1 - ALPHA)
  list(p = p, r = r, x = tb_s[p, "Yes"] / rowSums(tb_s[p, ]))
})
p_raw3 <- sapply(pr_l, function(o) o$r$p.value); p_adj3 <- p.adjust(p_raw3, "bonferroni")
bang39 <- do.call(rbind, lapply(seq_along(pr_l), function(i) { o <- pr_l[[i]]
  data.frame(paste(o$p, collapse = " - "), round(100 * o$x[[1]], 1), round(100 * o$x[[2]], 1),
             round(100 * (o$x[[1]] - o$x[[2]]), 2),
             sprintf("[%.2f; %.2f]", 100 * o$r$conf.int[1], 100 * o$r$conf.int[2]),
             fmt_p(p_raw3[i]), fmt_p(p_adj3[i]), ket_luan(p_adj3[i])) }))
names(bang39) <- c("Cặp phân khúc", "Tỉ lệ nhóm 1 (%)", "Tỉ lệ nhóm 2 (%)", "Hiệu (điểm %)",
                   "CI 95% của hiệu (điểm %)", "p-value", "p hiệu chỉnh", "Kết luận (α = 0.05)")
save_table("bang39.png", bang39, "Bảng 39. So sánh tỉ lệ CPU có tùy chọn nhúng giữa các phân khúc", cex = 0.85)

# Kiểm định độc lập chi bình phương (Bảng 40)
cv  <- function(ct, tab) sqrt(unname(ct$statistic) / (sum(tab) * (min(dim(tab)) - 1)))
ct4 <- chisq.test(tb_s); ct3 <- chisq.test(tb_s[1:3, ])
bang40 <- data.frame(c("4 phân khúc × tùy chọn nhúng", "3 phân khúc (không gồm Embedded) × tùy chọn nhúng"),
                     round(c(ct4$statistic, ct3$statistic), 2), c(ct4$parameter, ct3$parameter),
                     fmt_p(c(ct4$p.value, ct3$p.value)),
                     round(c(cv(ct4, tb_s), cv(ct3, tb_s[1:3, ])), 3),
                     ket_luan(c(ct4$p.value, ct3$p.value)))
names(bang40) <- c("Phạm vi", "χ²", "Bậc tự do", "p-value", "V Cramér", "Kết luận (α = 0.05)")
save_table("bang40.png", bang40, "Bảng 40. Kiểm định độc lập giữa phân khúc và tùy chọn nhúng")

## ---- 5.7.6 Hồi quy đơn (trên tập huấn luyện, cùng mẫu với mô hình 1) ---------------
bang41 <- do.call(rbind, lapply(vars[-1], function(v) {
  f <- lm(reformulate(v, "TDP"), data = train); s <- summary(f)
  data.frame(labels[[v]], round(coef(f)[[2]], 3), round(s$coefficients[2, 2], 3),
             fmt_p(s$coefficients[2, 4]), round(s$r.squared, 4), round(coef(m1)[[v]], 3))
}))
names(bang41) <- c("Biến X", "Hệ số (hồi quy đơn)", "Sai số chuẩn", "p-value", "R² (hồi quy đơn)",
                   "Hệ số (hồi quy bội, mô hình 1)")
save_table("bang41.png", bang41, "Bảng 41. Hồi quy đơn TDP ~ X và hệ số tương ứng trong hồi quy bội", cex = 0.9)

fs <- lm(TDP ~ nb_of_Cores, data = train)
show_save("hinh18_hoiquy_don.png", function() {
  op <- par(mfrow = c(1, 2), mar = c(4.5, 4.5, 2.5, 1), cex = 1.2); on.exit(par(op))
  xg <- data.frame(nb_of_Cores = seq(min(train$nb_of_Cores), max(train$nb_of_Cores), length.out = 100))
  pc <- predict(fs, xg, interval = "confidence")
  plot(train$nb_of_Cores, train$TDP, pch = 20, col = adjustcolor("steelblue", 0.4),
       ylim = c(0, max(pc[, "upr"], train$TDP) * 1.02),
       xlab = "Số nhân", ylab = "TDP (W)", main = "TDP theo số nhân")
  polygon(c(xg$nb_of_Cores, rev(xg$nb_of_Cores)), c(pc[, "lwr"], rev(pc[, "upr"])),
          col = adjustcolor("red", 0.25), border = NA)
  lines(xg$nb_of_Cores, pc[, "fit"], col = "red", lwd = 2)
  plot(fitted(fs), residuals(fs), pch = 20, col = adjustcolor("seagreen", 0.4),
       xlab = "Giá trị dự báo (W)", ylab = "Phần dư (W)", main = "Phần dư theo giá trị dự báo")
  abline(h = 0, lty = 2, col = "red", lwd = 2); lines(lowess(fitted(fs), residuals(fs)), col = "blue", lwd = 2)
}, w = 2000, h = 900)

## ---- 5.7.7 Hồi quy bội: mức quan trọng, sai số chuẩn bền vững, dự báo, tương tác ---
# (a) Kiểm định F từng phần và hệ số chuẩn hóa (Bảng 42)
d1   <- drop1(m1, test = "F"); rss1 <- sum(residuals(m1)^2)
Xm1  <- model.matrix(m1); bstd <- coef(m1)[-1] * apply(Xm1[, -1], 2, sd) / sd(train$TDP)
tl   <- attr(terms(m1), "term.labels"); asg1 <- attr(Xm1, "assign")[-1]
bstd_txt <- sapply(seq_along(tl), function(k) {
  b <- bstd[asg1 == k]
  if (length(b) == 1) sprintf("%.3f", b)
  else paste(sprintf("%s %.3f", sub("^Vertical_Segment", "", names(b)), b), collapse = "; ")
})
bang42 <- data.frame(tl, d1$Df[-1], round(d1$"F value"[-1], 1), fmt_p(d1$"Pr(>F)"[-1]),
                     round(d1$"Sum of Sq"[-1] / (d1$"Sum of Sq"[-1] + rss1), 3), bstd_txt)
names(bang42) <- c("Biến", "Bậc tự do", "F từng phần", "p-value", "R² riêng phần", "Hệ số chuẩn hóa β*")
save_table("bang42.png", bang42, "Bảng 42. Kiểm định F từng phần và hệ số chuẩn hóa của mô hình 1", cex = 0.9)

# (b) Sai số chuẩn bền vững HC3 (Bảng 43)
h1 <- hatvalues(m1); e1 <- residuals(m1)
XtXi <- solve(crossprod(Xm1)); mt <- crossprod(Xm1 * (e1 / (1 - h1)), Xm1 * (e1 / (1 - h1)))
se_hc3 <- sqrt(diag(XtXi %*% mt %*% XtXi)); t_hc3 <- coef(m1) / se_hc3
p_hc3 <- 2 * pt(-abs(t_hc3), df.residual(m1)); se_ols <- sm1$coefficients[, "Std. Error"]
p_ols <- sm1$coefficients[, "Pr(>|t|)"]
bang43 <- data.frame(rownames(sm1$coefficients), round(coef(m1), 3), round(se_ols, 3), round(se_hc3, 3),
                     round(se_hc3 / se_ols, 2), fmt_p(p_ols), fmt_p(p_hc3),
                     ifelse((p_ols < ALPHA) == (p_hc3 < ALPHA), "Không đổi", "Thay đổi"), row.names = NULL)
names(bang43) <- c("Hệ số", "Ước lượng", "SE (OLS)", "SE (HC3)", "Tỉ số HC3/OLS", "p (OLS)",
                   "p (HC3)", "Kết luận (5%)")
save_table("bang43.png", bang43, "Bảng 43. Sai số chuẩn OLS và sai số chuẩn bền vững HC3 của mô hình 1", cex = 0.85)

# (c) Dự báo cho một số cấu hình CPU giả định kèm khoảng dự báo 95% (Bảng 44)
nd <- data.frame(nb_of_Cores = c(4, 16, 2, 4), Processor_Base_Frequency = c(3.5, 2.4, 1.8, 2.0),
                 Lithography = c(14, 14, 14, 22),
                 Vertical_Segment = factor(c("Desktop", "Server", "Mobile", "Embedded"), levels = seg),
                 Embedded_Options_Available = factor(c("No", "No", "No", "Yes"), levels = c("No", "Yes")))
pr <- predict(m1, nd, interval = "prediction", level = 1 - ALPHA)
bang44 <- data.frame(c("A", "B", "C", "D"), nd$Vertical_Segment, nd$nb_of_Cores,
                     nd$Processor_Base_Frequency, nd$Lithography, nd$Embedded_Options_Available,
                     sprintf("%.1f", pr[, "fit"]),
                     sprintf("[%.1f; %.1f]%s", pmax(pr[, "lwr"], 0), pr[, "upr"],
                             ifelse(pr[, "lwr"] < 0, "*", "")))
names(bang44) <- c("CPU", "Phân khúc", "Số nhân", "Xung nhịp (GHz)", "Tiến trình (nm)", "Tùy chọn nhúng",
                   "TDP dự báo (W)", "Khoảng dự báo 95% (W)")
save_table("bang44.png", bang44, "Bảng 44. Dự báo TDP cho bốn cấu hình CPU giả định", cex = 0.9)

# (d) Độ phủ thực tế của khoảng dự báo 95% trên tập kiểm tra (Bảng 45)
pi_t <- predict(m1, test, interval = "prediction", level = 1 - ALPHA)
ins  <- test$TDP >= pi_t[, "lwr"] & test$TDP <= pi_t[, "upr"]; wid <- pi_t[, "upr"] - pi_t[, "lwr"]
cov_s <- tapply(ins, test$Vertical_Segment, mean); n_s <- table(test$Vertical_Segment)
bang45 <- data.frame(c(seg, "Toàn bộ"), c(as.vector(n_s), nrow(test)),
                     round(c(tapply(wid, test$Vertical_Segment, mean), mean(wid)), 1),
                     round(100 * c(cov_s, mean(ins)), 1))
names(bang45) <- c("Phân khúc", "n (tập kiểm tra)", "Độ rộng TB (W)", "Độ phủ thực tế (%)")
save_table("bang45.png", bang45, "Bảng 45. Độ phủ thực tế của khoảng dự báo 95% trên tập kiểm tra")

# (e) Mô hình mở rộng có tương tác Số nhân × Phân khúc (Bảng 46, 47)
m3 <- lm(TDP ~ nb_of_Cores * Vertical_Segment + Processor_Base_Frequency + Lithography +
           Embedded_Options_Available, data = train)
an13 <- anova(m1, m3); pr3 <- pmax(predict(m3, newdata = test), 0)
mt3  <- metrics(test$TDP, pr3)
bang46 <- data.frame(c("Mô hình 1 (không tương tác)", "Mô hình mở rộng (Số nhân × Phân khúc)"),
                     round(c(summary(m1)$adj.r.squared, summary(m3)$adj.r.squared), 4),
                     round(c(AIC(m1), AIC(m3)), 1),
                     c("-", sprintf("F = %.2f (p %s)", an13$F[2],
                                    ifelse(an13$"Pr(>F)"[2] < 0.001, "< 0.001", sprintf("= %.4f", an13$"Pr(>F)"[2])))),
                     round(c(mt1[["MAE"]], mt3[["MAE"]]), 2), round(c(mt1[["RMSE"]], mt3[["RMSE"]]), 2),
                     round(c(mt1[["R2"]], mt3[["R2"]]), 4))
names(bang46) <- c("Mô hình", "R² hiệu chỉnh", "AIC", "F so với mô hình 1", "MAE (W)", "RMSE (W)",
                   "R² (kiểm tra)")
save_table("bang46.png", bang46, "Bảng 46. So sánh mô hình 1 và mô hình có tương tác", cex = 0.85)

cf3 <- coef(m3); vc3 <- vcov(m3); nm3 <- names(cf3)
b_main <- cf3[["nb_of_Cores"]]
bang47 <- do.call(rbind, lapply(seg, function(s) {
  nmI <- paste0("nb_of_Cores:Vertical_Segment", s)
  if (s == "Desktop") { b <- b_main; v <- vc3["nb_of_Cores", "nb_of_Cores"] }
  else { b <- b_main + cf3[[nmI]]
         v <- vc3["nb_of_Cores", "nb_of_Cores"] + vc3[nmI, nmI] + 2 * vc3["nb_of_Cores", nmI] }
  tq <- qt(1 - ALPHA / 2, df.residual(m3))
  data.frame(s, round(b, 3), round(sqrt(v), 3), sprintf("[%.3f; %.3f]", b - tq * sqrt(v), b + tq * sqrt(v)))
}))
names(bang47) <- c("Phân khúc", "Hệ số của số nhân (W/nhân)", "Sai số chuẩn", "CI 95%")
save_table("bang47.png", bang47, "Bảng 47. Ảnh hưởng của số nhân lên TDP theo từng phân khúc (mô hình mở rộng)")

## ---- Xem nhanh trong console khi cần ----
# print(bang11); print(bang12); print(bang13); print(bang14); print(bang15)
# print(bang16); print(bang17); print(bang18); print(bang19); print(bang20)
# print(bang21); print(bang22); print(bang23); print(bang24); print(bang25); print(bang26)
# print(bang27); print(bang28); ... ; print(bang47)
# summary(m1); summary(m2); summary(m2_step)

###############################################################################
# HẾT
###############################################################################