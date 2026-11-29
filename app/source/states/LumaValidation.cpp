#include "LumaValidation.hpp"
#include <array>
#include <cstdio>
#include <cstring>
#include <format>
#include <string>
#include <vector>

namespace
{
    constexpr std::array<const char*, 10> kRequiredFiles = {
        "/luma/sysmodules/0004013000003202.ips",
        "/luma/sysmodules/0004013000003802.ips",
        "/luma/sysmodules/0004013000002902.ips",
        "/luma/sysmodules/0004013000002E02.ips",
        "/luma/sysmodules/0004013000002F02.ips",
        "/luma/titles/000400300000BC02/code.ips",
        "/luma/titles/000400300000BD02/code.ips",
        "/luma/titles/000400300000BE02/code.ips",
        "/luma/plugins/nimbus.3gx",
        "/3ds/juxt-prod.pem"
    };

    bool hasValidFirmHeader(const char* path)
    {
        FILE* f = std::fopen(path, "rb");
        if (!f) {
            return false;
        }

        char magic[4] = {};
        size_t readBytes = std::fread(magic, 1, sizeof(magic), f);
        std::fclose(f);

        return readBytes == sizeof(magic) && std::memcmp(magic, "FIRM", 4) == 0;
    }

    std::string formatMissingFiles(const std::vector<std::string>& files)
    {
        std::string list;
        for (const auto& file : files) {
            list += "- " + file + "\n";
        }
        return list;
    }
}

bool LumaValidation::checkSdModeAndBootFirm(MainStruct *mainStruct)
{
    s64 isSdMode = 0;
    svcGetSystemInfo(&isSdMode, 0x10000, 0x203);
    mainStruct->sdModeEnabled = (isSdMode != 0);
    mainStruct->bootFirmValid = hasValidFirmHeader("/boot.firm");

    return mainStruct->sdModeEnabled && mainStruct->bootFirmValid;
}

void LumaValidation::checkRequiredFiles(MainStruct *mainStruct)
{
    mainStruct->missingFiles.clear();

    for (const char* path : kRequiredFiles) {
        FILE* f = std::fopen(path, "rb");
        if (f) {
            std::fclose(f);
        } else {
            mainStruct->missingFiles.emplace_back(path);
        }
    }

    mainStruct->filesChecked = true;
}

bool LumaValidation::checkIfLumaOptionsEnabled(MainStruct *mainStruct, C3D_RenderTarget* top_screen, C3D_RenderTarget* bottom_screen, u32 kDown, u32 kHeld, touchPosition touch) 
{	
    kDown |= kHeld; // make kDown have held keys aswell

    C2D_SceneBegin(top_screen);
    DrawVersionString();
    
    C2D_SceneBegin(bottom_screen);

    // if running on citra/azahar, skip luma-specific checks
    s64 isCitra = 0;
    svcGetSystemInfo(&isCitra, 0x20000, 0);

    if (mainStruct->firstRunOfState) {
        checkRequiredFiles(mainStruct);

        if (!isCitra) {
            checkSdModeAndBootFirm(mainStruct);

            mainStruct->firmwareVersion = GetSystemInfoField(GetSystemInfoCFW, CFWSystemInfoField::FirmwareVersion);
            mainStruct->lumaVersion = UnpackLumaVersion(mainStruct->firmwareVersion);
            
            mainStruct->configVersion = GetSystemInfoField(GetSystemInfoCFW, CFWSystemInfoField::ConfigVersion);
            mainStruct->lumaConfigVersion = UnpackConfigVersion(mainStruct->configVersion);
            
            mainStruct->lumaOptions = GetSystemInfoField(GetSystemInfoCFW, CFWSystemInfoField::ConfigBits);
            mainStruct->externalFirmsAndModulesEnabled = GetLumaOptionByIndex(LumaConfigBitIndex::ExternalFirmsAndModules, mainStruct->lumaOptions);
            mainStruct->gamePatchingEnabled = GetLumaOptionByIndex(LumaConfigBitIndex::GamePatching, mainStruct->lumaOptions);
        }
    }

    if (isCitra) {
        if (mainStruct->missingFiles.empty()) {
            mainStruct->state = 1;
            return false;
        }

        DrawString(0.5f, defaultColor, std::format("Missing required Nimbus files on SD card:\n{}\nEnsure all patch and plugin files are placed properly. Press A to exit.", formatMissingFiles(mainStruct->missingFiles)), 0);
        if (kDown & KEY_A) return true;
        else if (kDown & KEY_X && kDown & KEY_Y) mainStruct->state = 1;
        return false;
    }

    // if Luma3DS is not running from SD card or /boot.firm is missing/invalid
    if (!mainStruct->sdModeEnabled || !mainStruct->bootFirmValid) {
        DrawString(0.5f, defaultColor, std::format("Luma3DS must be booted from the SD card with a valid /boot.firm file (SD mode: {}, boot.firm valid: {}).\n\nCheck your SD card and reboot your console. Press A to exit.", mainStruct->sdModeEnabled, mainStruct->bootFirmValid), 0);
        if (kDown & KEY_A) return true;
        else if (kDown & KEY_X && kDown & KEY_Y) mainStruct->state = 1;
    }
    // if the major version of luma3ds is under the targetLumaVersion, send an error
    else if (std::get<0>(mainStruct->lumaVersion) < targetLumaVersion) {
        DrawString(0.5f, defaultColor, std::format("Your Luma3DS version is out of date, it should be Luma3DS {} or newer for {} to function. Press A to exit.", targetLumaVersion, APP_TITLE), 0);
        
        // if A is pressed, return true to exit
        if (kDown & KEY_A) return true;
    }
    // else if either external firms and modules or game patching is not enabled, send another error and draw luma info if b is pressed
    else if (!mainStruct->externalFirmsAndModulesEnabled || !mainStruct->gamePatchingEnabled) {
        if (kDown & KEY_B) {
            drawLumaInfo(mainStruct);
        }
        else {
            DrawString(0.5f, defaultColor, std::format("Enable external FIRMs and modules: {}\nEnable game patching: {}\n\nFor {} to work, both of these Luma3DS options should be ENABLED. To open Luma3DS settings, hold SELECT while booting your system.\n\n\
If you are sure both options are enabled and the options shown don't match your Luma3DS settings, please open a support thread on our forum with an image of the more information screen attached.\nPress A to exit, or hold B for more information.", mainStruct->externalFirmsAndModulesEnabled, mainStruct->gamePatchingEnabled, APP_TITLE), 0);
        }

        // if A is pressed, return true to exit, else if X and Y is pressed
        if (kDown & KEY_A) return true;
        else if (kDown & KEY_X && kDown & KEY_Y) mainStruct->state = 1; // bypass if I need some time to fix it and get it released
    }
    // if any expected patch, plugin, or certificate file is missing
    else if (!mainStruct->missingFiles.empty()) {
        DrawString(0.5f, defaultColor, std::format("Missing required Nimbus files:\n{}\nReinstall or update {} to restore missing files. Press A to exit.", formatMissingFiles(mainStruct->missingFiles), APP_TITLE), 0);
        if (kDown & KEY_A) return true;
        else if (kDown & KEY_X && kDown & KEY_Y) mainStruct->state = 1;
    }
    else {
        if (kDown & KEY_A) drawLumaInfo(mainStruct);
        else mainStruct->state = 1; // if A is held, show information, else go to the main menu
    }
    
    return false;
}
