FROM devkitpro/devkitarm:latest

ENV DEVKITPRO=/opt/devkitpro
ENV DEVKITARM=/opt/devkitpro/devkitARM
ENV PATH="${DEVKITPRO}/tools/bin:${DEVKITARM}/bin:${PATH}"

# Dépendances système pour compiler les outils annexes
RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential \
    cmake \
    git \
    ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# Installation de CTRPluginFramework (en-têtes et libctrpf.a) depuis CTRPluginFramework-BlankTemplate
WORKDIR /tmp/ctrpf
RUN git clone --depth 1 https://github.com/PabloMK7/CTRPluginFramework-BlankTemplate.git \
    && find CTRPluginFramework-BlankTemplate -maxdepth 4 \
    && mkdir -p "${DEVKITPRO}/include" "${DEVKITPRO}/lib" "${DEVKITPRO}/libctrpf" \
    && HPP_DIR=$(find CTRPluginFramework-BlankTemplate -name "CTRPluginFramework.hpp" -exec dirname {} \; | head -n 1) \
    && if [ -n "$HPP_DIR" ]; then \
         cp -r "$HPP_DIR"/* "${DEVKITPRO}/include/" \
         && cp -r "$HPP_DIR"/* "${DEVKITPRO}/libctrpf/"; \
       fi \
    && LIB_FILE=$(find CTRPluginFramework-BlankTemplate -name "libctrpf.a" | head -n 1) \
    && if [ -n "$LIB_FILE" ]; then \
         cp "$LIB_FILE" "${DEVKITPRO}/lib/" \
         && cp "$LIB_FILE" "${DEVKITPRO}/libctrpf/"; \
       fi \
    && rm -rf /tmp/ctrpf

WORKDIR /tmp/tools
RUN (git clone --depth 1 https://github.com/PabloMK7/3gxtool.git \
    && cmake -S 3gxtool -B 3gxtool/build -DCMAKE_BUILD_TYPE=Release \
    && cmake --build 3gxtool/build -j"$(nproc)" \
    && cp 3gxtool/build/3gxtool "${DEVKITPRO}/tools/bin/") || echo "3gxtool skipped" \
    && (git clone --depth 1 https://github.com/carstene1ns/3ds-bannertool.git \
    && cmake -S 3ds-bannertool -B 3ds-bannertool/build -DCMAKE_BUILD_TYPE=Release \
    && cmake --build 3ds-bannertool/build -j"$(nproc)" \
    && cp 3ds-bannertool/build/bannertool "${DEVKITPRO}/tools/bin/") || echo "bannertool skipped" \
    && rm -rf /tmp/tools

WORKDIR /workspace
