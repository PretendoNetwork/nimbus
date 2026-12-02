FROM pablomk7/libctrpf:0.8.0

# S'assurer que les paquets de base et les bibliothèques 3DS supplémentaires (citro2d/citro3d/portlibs) sont présents si requis par app/
RUN apt-get update && apt-get install -y --no-install-recommends \
    git \
    make \
    cmake \
    python3 \
    && rm -rf /var/lib/apt/lists/* \
    && if command -v dkp-pacman >/dev/null 2>&1; then \
         dkp-pacman -Sy --noconfirm 3ds-dev || true; \
       fi

WORKDIR /workspace
