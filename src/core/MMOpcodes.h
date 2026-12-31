#pragma once
#include "MMTypes.h"
//
//  MMOpcodes.h - Complete 256-opcode TAOCP MMIX ISA table, special register definitions & disassembler.
//

// Special register indices (0..31) per TAOCP Vol. 1 Fasc. 1.
enum MMSpecialReg : uint8_t
{
    MM_rB = 0,    // bootstrap register (trip)
    MM_rD = 1,    // dividend register (DIVU)
    MM_rE = 2,    // epsilon register (FCMPE/FEQLE/FUNE)
    MM_rH = 3,    // himult register (MULU)
    MM_rJ = 4,    // return-jump register (PUSHJ/PUSHGO/POP)
    MM_rM = 5,    // multiplex mask register (MUX)
    MM_rR = 6,    // remainder register (DIV/DIVU)
    MM_rBB = 7,   // bootstrap register (trap)
    MM_rC = 8,    // cycle counter (read-only)
    MM_rN = 9,    // serial number (read-only)
    MM_rO = 10,   // register stack offset (read-only)
    MM_rS = 11,   // register stack pointer (read-only)
    MM_rI = 12,   // interval counter (privileged write)
    MM_rT = 13,   // trap address register (privileged)
    MM_rTT = 14,  // dynamic trap address register (privileged)
    MM_rK = 15,   // interrupt mask register (privileged)
    MM_rQ = 16,   // interrupt request register (privileged)
    MM_rU = 17,   // usage counter (privileged write)
    MM_rV = 18,   // virtual translation register (privileged)
    MM_rG = 19,   // global threshold register (32 <= rG <= 255)
    MM_rL = 20,   // local threshold register (0 <= rL <= rG)
    MM_rA = 21,   // arithmetic status register (18-bit)
    MM_rF = 22,   // failure location register
    MM_rP = 23,   // prediction register (CSWAP)
    MM_rW = 24,   // where-interrupted register (trip)
    MM_rX = 25,   // execution register (trip)
    MM_rY = 26,   // Y operand (trip)
    MM_rZ = 27,   // Z operand (trip)
    MM_rWW = 28,  // where-interrupted register (trap)
    MM_rXX = 29,  // execution register (trap)
    MM_rYY = 30,  // Y operand (trap)
    MM_rZZ = 31   // Z operand (trap)
};

// Operand formatting / decode flags (inspired by Knuth's mmix-sim.w).
enum MMOpFlags : uint32_t
{
    MM_OPF_NONE = 0x0000U,
    MM_OPF_Z_IMM = 0x0001U,     // Z is immediate byte
    MM_OPF_Z_REG = 0x0002U,     // Z is register $Z
    MM_OPF_Y_IMM = 0x0004U,     // Y is immediate byte (e.g., NEG, rounding mode)
    MM_OPF_Y_REG = 0x0008U,     // Y is register $Y
    MM_OPF_X_REG = 0x0010U,     // X is source register $X (stores, branches)
    MM_OPF_X_DEST = 0x0020U,    // X is destination register $X (promotes marginal reg)
    MM_OPF_REL_YZ = 0x0040U,    // YZ is 16-bit relative offset (forward if even, back if odd)
    MM_OPF_REL_XYZ = 0x0080U,   // XYZ is 24-bit relative offset (JMP/JMPB)
    MM_OPF_WYDE_YZ = 0x0100U,   // YZ is 16-bit wyde immediate (SETH..ANDNL)
    MM_OPF_MEM_ADDR = 0x0200U,  // Y + Z forms memory address
    MM_OPF_SPECIAL = 0x0400U    // Special format (TRAP, TRIP, GET, PUT, POP, SAVE, UNSAVE, RESUME, SYNC, SWYM)
};

struct MMOpcodeInfo
{
    uint8_t opcode;
    const char* name;      // Primary mnemonic (e.g., "ADD", "ADDI", "BZ", "BZB")
    const char* baseName;  // Assembly base mnemonic (e.g., "ADD" for both ADD/ADDI, "BZ" for BZ/BZB)
    uint32_t flags;
    uint8_t mems;    // Nominal TAOCP mems cost (mu)
    uint8_t oops;    // Nominal TAOCP oops cost (upsilon)
    const char* summary;  // Short human-readable summary for ISA reference & hover
};

// Optional callback to resolve an address to a symbol name during disassembly.
typedef bool (*MMSymLookupFn)(uint64_t addr, MMString* outName, void* ud);

class MMOpcodes
{
public:
    static const MMOpcodeInfo& Get(uint8_t opcode);
    static const char* SpecialRegName(uint8_t regIdx);
    static int32_t FindSpecialReg(const char* name);  // returns 0..31 or -1
    static MMString Disassemble(uint64_t loc, uint32_t tetra, MMSymLookupFn symFn = nullptr, void* ud = nullptr);
    static MMString FormatHex64(uint64_t v);
    static MMString FormatHex32(uint32_t v);
    static MMString ExportIsaReferenceJson();
};
