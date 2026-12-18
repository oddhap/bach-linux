# Adreno 505 (freedreno): Chromium GPU rasterization leaves pages blank in
# QtWebEngine (Angelfish). Rasterize on the CPU, keep GPU compositing.
export QTWEBENGINE_CHROMIUM_FLAGS="--disable-gpu-rasterization"
