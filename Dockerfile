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

# Installation de libctrpf depuis CTRPluginFramework-BlankTemplate (PabloMK7)
WORKDIR /tmp/ctrpf
RUN git clone --depth 1 https://github.com/PabloMK7/CTRPluginFramework-BlankTemplate.git \
    && ls -la CTRPluginFramework-BlankTemplate \
    && if [ -d "CTRPluginFramework-BlankTemplate/libctrpf" ]; then \
         cp -r CTRPluginFramework-BlankTemplate/libctrpf/* "${DEVKITPRO}/"; \
       elif [ -d "CTRPluginFramework-BlankTemplate/include" ] || [ -d "CTRPluginFramework-BlankTemplate/lib" ]; then \
         cp -r CTRPluginFramework-BlankTemplate/include CTRPluginFramework-BlankTemplate/lib "${DEVKITPRO}/" 2>/dev/null || true; \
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
