#pragma once
#include "MMTypes.h"
//
//  MMObject.h - Standard Donald E. Knuth MMIX Object (.mmo) binary reader & writer.
//
//  Implements the official TAOCP / mmix-mmo.w binary format (lop_quote, lop_loc,
//  lop_skip, lop_fixo, lop_fixr, lop_fixrx, lop_file, lop_line, lop_spec, lop_pre,
//  lop_post, lop_stab, lop_end).
//

#include "MMAssembler.h"

class MMObject
{
public:
    static const uint8_t kMmoLop = 0x98U;

    // Quick magic check (first 3 bytes == 0x98 0x09 0x01 and size % 4 == 0).
    static bool IsMmoBinary(const uint8_t* data, size_t len);

    // Serialize an assembled MMAsmResult into standard Knuth .mmo binary format.
    static bool WriteMmo(const MMAsmResult& asmRes, MMBuffer& outBuf);

    // Parse a standard Knuth .mmo binary into MMAsmResult (loadable into MMMachine).
    static bool LoadMmo(const uint8_t* data, size_t len, MMAsmResult& outResult);
};
