#pragma once
#include "MMTypes.h"
//
//  MMTaocpExercises.h - Built-in TAOCP Coding Exercises Anthology Part 1 (ex01..ex64)
//  with authentic Knuth difficulty ratings ([15]..[35], including M mathematical tags).
//

#include "MMStore.h"

class MMTaocpExercises
{
public:
    static int32_t Count();
    static const MMPreset* At(int32_t idx);
};
