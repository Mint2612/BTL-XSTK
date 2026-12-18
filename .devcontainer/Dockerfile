FROM rocker/r-ver:4.5.1

# fonts-dejavu: vẽ chữ tiếng Việt trong ảnh PNG; git: dùng trong Codespaces
RUN apt-get update \
 && apt-get install -y --no-install-recommends fontconfig fonts-dejavu-core git git-lfs \
 && rm -rf /var/lib/apt/lists/*

# Dừng build ngay nếu R không vẽ được PNG
RUN Rscript -e 'stopifnot(capabilities("cairo"))'
