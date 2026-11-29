#pragma once

#include <string>
#include <vector>
#include <array>
#include "../common.hpp"

namespace LumaValidation
{
    bool checkSdModeAndBootFirm(MainStruct *mainStruct);
    void checkRequiredFiles(MainStruct *mainStruct);
    bool checkIfLumaOptionsEnabled(MainStruct *mainStruct, C3D_RenderTarget* top_screen, C3D_RenderTarget* bottom_screen, u32 kDown, u32 kHeld, touchPosition touch);
}
