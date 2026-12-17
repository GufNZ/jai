// Ignacio's NVIDIA Texture Tools (https://github.com/castano/nvidia-texture-tools)

#if OS == .WINDOWS {
    #load "windows.jai";

    #scope_module
    #import "Windows"; // For Msvc_Destructor_Flags

} else #if OS == .LINUX {
    #load "linux.jai";
} else #if OS == .MACOS {
    #load "macos.jai";
} else #if OS == .PS5 {
    #load "ps5.jai";
} else #if OS == .NN_SWITCH2 {
    #if CPU == .X64 {
        #load "windows.jai";

        #scope_module
        using,only(Msvc_Destructor_Flags) Windows :: #import "Windows";
    } else {
        #assert(false);
    }
} else {
    #assert(false);
}

