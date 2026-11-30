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

# Installation de CTRPluginFramework depuis la release v0.8.0 de CTRPluginFramework-BlankTemplate
WORKDIR /tmp/ctrpf
RUN apt-get update && apt-get install -y --no-install-recommends curl unzip python3 \
    && rm -rf /var/lib/apt/lists/* \
    && curl -sSL https://api.github.com/repos/PabloMK7/CTRPluginFramework-BlankTemplate/releases/latest \
       | python3 -c "import sys, json; data=json.load(sys.stdin); print('\n'.join(a['browser_download_url'] for a in data.get('assets', [])))" \
    && mkdir -p "${DEVKITPRO}/include" "${DEVKITPRO}/lib" "${DEVKITPRO}/libctrpf"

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
