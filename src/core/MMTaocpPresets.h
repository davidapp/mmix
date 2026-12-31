#pragma once
#include "MMTypes.h"
//
//  MMTaocpPresets.h - Built-in 64-program TAOCP MMIX Example Anthology (Vol. 1 - Vol. 4B).
//

#include "MMStore.h"

class MMTaocpPresets
{
public:
    static int32_t Count();
    static const MMPreset* At(int32_t idx);
};
