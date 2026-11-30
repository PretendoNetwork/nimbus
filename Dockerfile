FROM devkitpro/devkitarm:latest

ENV DEVKITPRO=/opt/devkitpro
ENV DEVKITARM=/opt/devkitpro/devkitARM
ENV PATH="${DEVKITPRO}/tools/bin:${DEVKITARM}/bin:${PATH}"

# Dépendances système pour compiler les outils annexes et extraire les paquets
RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential \
    cmake \
    curl \
    git \
    ca-certificates \
    zstd \
    && rm -rf /var/lib/apt/lists/*

# Installation directe de libctrpf depuis GitHub (contourne le 403 de pkg.devkitpro.org)
WORKDIR /tmp/pkg
RUN git clone --depth 1 https://github.com/thepixellizeross/packages.git \
    && PKG_FILE=$(find packages -name "libctrpf-*.pkg.tar.*" | head -n 1) \
    && tar --use-compress-program=unzstd -xf "$PKG_FILE" -C / \
    && rm -rf /tmp/pkg

# Compilation et installation de 3gxtool et bannertool
WORKDIR /tmp/tools
RUN git clone --depth 1 https://github.com/PabloMK7/3gxtool.git \
    && cmake -S 3gxtool -B 3gxtool/build -DCMAKE_BUILD_TYPE=Release \
    && cmake --build 3gxtool/build -j"$(nproc)" \
    && cp 3gxtool/build/3gxtool "${DEVKITPRO}/tools/bin/" \
    && git clone --depth 1 https://github.com/carstene1ns/3ds-bannertool.git \
    && cmake -S 3ds-bannertool -B 3ds-bannertool/build -DCMAKE_BUILD_TYPE=Release \
    && cmake --build 3ds-bannertool/build -j"$(nproc)" \
    && cp 3ds-bannertool/build/bannertool "${DEVKITPRO}/tools/bin/" \
    && rm -rf /tmp/tools

WORKDIR /workspace
