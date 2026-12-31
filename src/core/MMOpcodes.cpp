//
//  MMOpcodes.cpp - Complete 256-opcode TAOCP MMIX ISA table & disassembler.
//

#include "MMTypes.h"
#include "MMOpcodes.h"
namespace
{

static const char* const kSpecialNames[32] = { "rB", "rD", "rE", "rH",  "rJ", "rM", "rR",  "rBB", "rC",  "rN", "rO",
                                         "rS", "rI", "rT", "rTT", "rK", "rQ", "rU",  "rV",  "rG",  "rL", "rA",
                                         "rF", "rP", "rW", "rX",  "rY", "rZ", "rWW", "rXX", "rYY", "rZZ" };

#define RRR (MM_OPF_X_DEST | MM_OPF_Y_REG | MM_OPF_Z_REG)
#define RRI (MM_OPF_X_DEST | MM_OPF_Y_REG | MM_OPF_Z_IMM)
#define RIR (MM_OPF_X_DEST | MM_OPF_Y_IMM | MM_OPF_Z_REG)
#define RII (MM_OPF_X_DEST | MM_OPF_Y_IMM | MM_OPF_Z_IMM)
#define BR (MM_OPF_X_REG | MM_OPF_REL_YZ)
#define LDR (MM_OPF_X_DEST | MM_OPF_Y_REG | MM_OPF_Z_REG | MM_OPF_MEM_ADDR)
#define LDI (MM_OPF_X_DEST | MM_OPF_Y_REG | MM_OPF_Z_IMM | MM_OPF_MEM_ADDR)
#define STR (MM_OPF_X_REG | MM_OPF_Y_REG | MM_OPF_Z_REG | MM_OPF_MEM_ADDR)
#define STI (MM_OPF_X_REG | MM_OPF_Y_REG | MM_OPF_Z_IMM | MM_OPF_MEM_ADDR)
#define WYM (MM_OPF_X_DEST | MM_OPF_WYDE_YZ)
#define WYO (MM_OPF_X_DEST | MM_OPF_X_REG | MM_OPF_WYDE_YZ)
#define SPC (MM_OPF_SPECIAL)

static const MMOpcodeInfo kOpcodes[256] = {
    // 0x00..0x0F
    { 0x00, "TRAP", "TRAP", SPC, 0, 5, "Programmed OS trap (Halt/Fopen/Fputs/Fgets/...)" },
    { 0x01, "FCMP", "FCMP", RRR, 0, 1, "Floating compare (-1, 0, +1)" },
    { 0x02, "FUN", "FUN", RRR, 0, 1, "Floating unordered (1 if NaN, else 0)" },
    { 0x03, "FEQL", "FEQL", RRR, 0, 1, "Floating equal to (1 if equal, else 0)" },
    { 0x04, "FADD", "FADD", RRR, 0, 4, "Floating add ($Y + $Z)" },
    { 0x05, "FIX", "FIX", RIR, 0, 4, "Convert float $Z to signed int (rounding mode Y)" },
    { 0x06, "FSUB", "FSUB", RRR, 0, 4, "Floating subtract ($Y - $Z)" },
    { 0x07, "FIXU", "FIXU", RIR, 0, 4, "Convert float $Z to unsigned int (rounding mode Y)" },
    { 0x08, "FLOT", "FLOT", RIR, 0, 4, "Convert signed int $Z to float (rounding mode Y)" },
    { 0x09, "FLOTI", "FLOT", RII, 0, 4, "Convert immediate Z to float (rounding mode Y)" },
    { 0x0A, "FLOTU", "FLOTU", RIR, 0, 4, "Convert unsigned int $Z to float (rounding mode Y)" },
    { 0x0B, "FLOTUI", "FLOTU", RII, 0, 4, "Convert immediate Z to float unsigned (rounding mode Y)" },
    { 0x0C, "SFLOT", "SFLOT", RIR, 0, 4, "Convert signed int $Z to short float" },
    { 0x0D, "SFLOTI", "SFLOT", RII, 0, 4, "Convert immediate Z to short float" },
    { 0x0E, "SFLOTU", "SFLOTU", RIR, 0, 4, "Convert unsigned int $Z to short float" },
    { 0x0F, "SFLOTUI", "SFLOTU", RII, 0, 4, "Convert immediate Z to short float unsigned" },

    // 0x10..0x1F
    { 0x10, "FMUL", "FMUL", RRR, 0, 4, "Floating multiply ($Y * $Z)" },
    { 0x11, "FCMPE", "FCMPE", RRR, 0, 4, "Floating compare w.r.t. epsilon rE" },
    { 0x12, "FUNE", "FUNE", RRR, 0, 1, "Floating unordered w.r.t. epsilon rE" },
    { 0x13, "FEQLE", "FEQLE", RRR, 0, 4, "Floating equivalent w.r.t. epsilon rE" },
    { 0x14, "FDIV", "FDIV", RRR, 0, 40, "Floating divide ($Y / $Z)" },
    { 0x15, "FSQRT", "FSQRT", RIR, 0, 40, "Floating square root of $Z (rounding mode Y)" },
    { 0x16, "FREM", "FREM", RRR, 0, 4, "IEEE floating remainder ($Y rem $Z)" },
    { 0x17, "FINT", "FINT", RIR, 0, 4, "Floating round to integer (rounding mode Y)" },
    { 0x18, "MUL", "MUL", RRR, 0, 10, "Signed multiply ($Y * $Z, overflow V)" },
    { 0x19, "MULI", "MUL", RRI, 0, 10, "Signed multiply immediate ($Y * Z, overflow V)" },
    { 0x1A, "MULU", "MULU", RRR, 0, 10, "Unsigned 64x64->128 multiply (lo->$X, hi->rH)" },
    { 0x1B, "MULUI", "MULU", RRI, 0, 10, "Unsigned multiply immediate (lo->$X, hi->rH)" },
    { 0x1C, "DIV", "DIV", RRR, 0, 60, "Signed floor divide ($Y / $Z -> $X, rem -> rR)" },
    { 0x1D, "DIVI", "DIV", RRI, 0, 60, "Signed floor divide immediate" },
    { 0x1E, "DIVU", "DIVU", RRR, 0, 60, "Unsigned 128/64 divide ((rD*2^64+$Y)/$Z -> $X, rR)" },
    { 0x1F, "DIVUI", "DIVU", RRI, 0, 60, "Unsigned 128/64 divide immediate" },

    // 0x20..0x2F
    { 0x20, "ADD", "ADD", RRR, 0, 1, "Signed add ($Y + $Z, overflow V)" },
    { 0x21, "ADDI", "ADD", RRI, 0, 1, "Signed add immediate ($Y + Z, overflow V)" },
    { 0x22, "ADDU", "ADDU", RRR, 0, 1, "Unsigned add ($Y + $Z mod 2^64)" },
    { 0x23, "ADDUI", "ADDU", RRI, 0, 1, "Unsigned add immediate ($Y + Z mod 2^64)" },
    { 0x24, "SUB", "SUB", RRR, 0, 1, "Signed subtract ($Y - $Z, overflow V)" },
    { 0x25, "SUBI", "SUB", RRI, 0, 1, "Signed subtract immediate ($Y - Z, overflow V)" },
    { 0x26, "SUBU", "SUBU", RRR, 0, 1, "Unsigned subtract ($Y - $Z mod 2^64)" },
    { 0x27, "SUBUI", "SUBU", RRI, 0, 1, "Unsigned subtract immediate ($Y - Z mod 2^64)" },
    { 0x28, "2ADDU", "2ADDU", RRR, 0, 1, "Times 2 and add unsigned (2*$Y + $Z)" },
    { 0x29, "2ADDUI", "2ADDU", RRI, 0, 1, "Times 2 and add unsigned immediate (2*$Y + Z)" },
    { 0x2A, "4ADDU", "4ADDU", RRR, 0, 1, "Times 4 and add unsigned (4*$Y + $Z)" },
    { 0x2B, "4ADDUI", "4ADDU", RRI, 0, 1, "Times 4 and add unsigned immediate (4*$Y + Z)" },
    { 0x2C, "8ADDU", "8ADDU", RRR, 0, 1, "Times 8 and add unsigned (8*$Y + $Z)" },
    { 0x2D, "8ADDUI", "8ADDU", RRI, 0, 1, "Times 8 and add unsigned immediate (8*$Y + Z)" },
    { 0x2E, "16ADDU", "16ADDU", RRR, 0, 1, "Times 16 and add unsigned (16*$Y + $Z)" },
    { 0x2F, "16ADDUI", "16ADDU", RRI, 0, 1, "Times 16 and add unsigned immediate (16*$Y + Z)" },

    // 0x30..0x3F
    { 0x30, "CMP", "CMP", RRR, 0, 1, "Signed compare (-1, 0, +1)" },
    { 0x31, "CMPI", "CMP", RRI, 0, 1, "Signed compare immediate (-1, 0, +1)" },
    { 0x32, "CMPU", "CMPU", RRR, 0, 1, "Unsigned compare (-1, 0, +1)" },
    { 0x33, "CMPUI", "CMPU", RRI, 0, 1, "Unsigned compare immediate (-1, 0, +1)" },
    { 0x34, "NEG", "NEG", RIR, 0, 1, "Signed negate (Y - $Z, overflow V)" },
    { 0x35, "NEGI", "NEG", RII, 0, 1, "Signed negate immediate (Y - Z)" },
    { 0x36, "NEGU", "NEGU", RIR, 0, 1, "Unsigned negate (Y - $Z mod 2^64)" },
    { 0x37, "NEGUI", "NEGU", RII, 0, 1, "Unsigned negate immediate (Y - Z mod 2^64)" },
    { 0x38, "SL", "SL", RRR, 0, 1, "Signed shift left ($Y << $Z, overflow V)" },
    { 0x39, "SLI", "SL", RRI, 0, 1, "Signed shift left immediate ($Y << Z, overflow V)" },
    { 0x3A, "SLU", "SLU", RRR, 0, 1, "Unsigned shift left ($Y << $Z)" },
    { 0x3B, "SLUI", "SLU", RRI, 0, 1, "Unsigned shift left immediate ($Y << Z)" },
    { 0x3C, "SR", "SR", RRR, 0, 1, "Signed arithmetic shift right ($Y >> $Z)" },
    { 0x3D, "SRI", "SR", RRI, 0, 1, "Signed arithmetic shift right immediate" },
    { 0x3E, "SRU", "SRU", RRR, 0, 1, "Unsigned logical shift right ($Y >>> $Z)" },
    { 0x3F, "SRUI", "SRU", RRI, 0, 1, "Unsigned logical shift right immediate" },

    // 0x40..0x4F (Branches)
    { 0x40, "BN", "BN", BR, 0, 1, "Branch if negative ($X < 0, forward)" },
    { 0x41, "BNB", "BN", BR, 0, 1, "Branch if negative ($X < 0, backward)" },
    { 0x42, "BZ", "BZ", BR, 0, 1, "Branch if zero ($X == 0, forward)" },
    { 0x43, "BZB", "BZ", BR, 0, 1, "Branch if zero ($X == 0, backward)" },
    { 0x44, "BP", "BP", BR, 0, 1, "Branch if positive ($X > 0, forward)" },
    { 0x45, "BPB", "BP", BR, 0, 1, "Branch if positive ($X > 0, backward)" },
    { 0x46, "BOD", "BOD", BR, 0, 1, "Branch if odd ($X & 1, forward)" },
    { 0x47, "BODB", "BOD", BR, 0, 1, "Branch if odd ($X & 1, backward)" },
    { 0x48, "BNN", "BNN", BR, 0, 1, "Branch if nonnegative ($X >= 0, forward)" },
    { 0x49, "BNNB", "BNN", BR, 0, 1, "Branch if nonnegative ($X >= 0, backward)" },
    { 0x4A, "BNZ", "BNZ", BR, 0, 1, "Branch if nonzero ($X != 0, forward)" },
    { 0x4B, "BNZB", "BNZ", BR, 0, 1, "Branch if nonzero ($X != 0, backward)" },
    { 0x4C, "BNP", "BNP", BR, 0, 1, "Branch if nonpositive ($X <= 0, forward)" },
    { 0x4D, "BNPB", "BNP", BR, 0, 1, "Branch if nonpositive ($X <= 0, backward)" },
    { 0x4E, "BEV", "BEV", BR, 0, 1, "Branch if even (($X & 1) == 0, forward)" },
    { 0x4F, "BEVB", "BEV", BR, 0, 1, "Branch if even (($X & 1) == 0, backward)" },

    // 0x50..0x5F (Probable Branches)
    { 0x50, "PBN", "PBN", BR, 0, 1, "Probable branch if negative (forward)" },
    { 0x51, "PBNB", "PBN", BR, 0, 1, "Probable branch if negative (backward)" },
    { 0x52, "PBZ", "PBZ", BR, 0, 1, "Probable branch if zero (forward)" },
    { 0x53, "PBZB", "PBZ", BR, 0, 1, "Probable branch if zero (backward)" },
    { 0x54, "PBP", "PBP", BR, 0, 1, "Probable branch if positive (forward)" },
    { 0x55, "PBPB", "PBP", BR, 0, 1, "Probable branch if positive (backward)" },
    { 0x56, "PBOD", "PBOD", BR, 0, 1, "Probable branch if odd (forward)" },
    { 0x57, "PBODB", "PBOD", BR, 0, 1, "Probable branch if odd (backward)" },
    { 0x58, "PBNN", "PBNN", BR, 0, 1, "Probable branch if nonnegative (forward)" },
    { 0x59, "PBNNB", "PBNN", BR, 0, 1, "Probable branch if nonnegative (backward)" },
    { 0x5A, "PBNZ", "PBNZ", BR, 0, 1, "Probable branch if nonzero (forward)" },
    { 0x5B, "PBNZB", "PBNZ", BR, 0, 1, "Probable branch if nonzero (backward)" },
    { 0x5C, "PBNP", "PBNP", BR, 0, 1, "Probable branch if nonpositive (forward)" },
    { 0x5D, "PBNPB", "PBNP", BR, 0, 1, "Probable branch if nonpositive (backward)" },
    { 0x5E, "PBEV", "PBEV", BR, 0, 1, "Probable branch if even (forward)" },
    { 0x5F, "PBEVB", "PBEV", BR, 0, 1, "Probable branch if even (backward)" },

    // 0x60..0x6F (Conditional Set)
    { 0x60, "CSN", "CSN", RRR, 0, 1, "Conditional set if $Y < 0" },
    { 0x61, "CSNI", "CSN", RRI, 0, 1, "Conditional set immediate if $Y < 0" },
    { 0x62, "CSZ", "CSZ", RRR, 0, 1, "Conditional set if $Y == 0" },
    { 0x63, "CSZI", "CSZ", RRI, 0, 1, "Conditional set immediate if $Y == 0" },
    { 0x64, "CSP", "CSP", RRR, 0, 1, "Conditional set if $Y > 0" },
    { 0x65, "CSPI", "CSP", RRI, 0, 1, "Conditional set immediate if $Y > 0" },
    { 0x66, "CSOD", "CSOD", RRR, 0, 1, "Conditional set if $Y odd" },
    { 0x67, "CSODI", "CSOD", RRI, 0, 1, "Conditional set immediate if $Y odd" },
    { 0x68, "CSNN", "CSNN", RRR, 0, 1, "Conditional set if $Y >= 0" },
    { 0x69, "CSNNI", "CSNN", RRI, 0, 1, "Conditional set immediate if $Y >= 0" },
    { 0x6A, "CSNZ", "CSNZ", RRR, 0, 1, "Conditional set if $Y != 0" },
    { 0x6B, "CSNZI", "CSNZ", RRI, 0, 1, "Conditional set immediate if $Y != 0" },
    { 0x6C, "CSNP", "CSNP", RRR, 0, 1, "Conditional set if $Y <= 0" },
    { 0x6D, "CSNPI", "CSNP", RRI, 0, 1, "Conditional set immediate if $Y <= 0" },
    { 0x6E, "CSEV", "CSEV", RRR, 0, 1, "Conditional set if $Y even" },
    { 0x6F, "CSEVI", "CSEV", RRI, 0, 1, "Conditional set immediate if $Y even" },

    // 0x70..0x7F (Zero or Set)
    { 0x70, "ZSN", "ZSN", RRR, 0, 1, "Zero or set if $Y < 0" },
    { 0x71, "ZSNI", "ZSN", RRI, 0, 1, "Zero or set immediate if $Y < 0" },
    { 0x72, "ZSZ", "ZSZ", RRR, 0, 1, "Zero or set if $Y == 0" },
    { 0x73, "ZSZI", "ZSZ", RRI, 0, 1, "Zero or set immediate if $Y == 0" },
    { 0x74, "ZSP", "ZSP", RRR, 0, 1, "Zero or set if $Y > 0" },
    { 0x75, "ZSPI", "ZSP", RRI, 0, 1, "Zero or set immediate if $Y > 0" },
    { 0x76, "ZSOD", "ZSOD", RRR, 0, 1, "Zero or set if $Y odd" },
    { 0x77, "ZSODI", "ZSOD", RRI, 0, 1, "Zero or set immediate if $Y odd" },
    { 0x78, "ZSNN", "ZSNN", RRR, 0, 1, "Zero or set if $Y >= 0" },
    { 0x79, "ZSNNI", "ZSNN", RRI, 0, 1, "Zero or set immediate if $Y >= 0" },
    { 0x7A, "ZSNZ", "ZSNZ", RRR, 0, 1, "Zero or set if $Y != 0" },
    { 0x7B, "ZSNZI", "ZSNZ", RRI, 0, 1, "Zero or set immediate if $Y != 0" },
    { 0x7C, "ZSNP", "ZSNP", RRR, 0, 1, "Zero or set if $Y <= 0" },
    { 0x7D, "ZSNPI", "ZSNP", RRI, 0, 1, "Zero or set immediate if $Y <= 0" },
    { 0x7E, "ZSEV", "ZSEV", RRR, 0, 1, "Zero or set if $Y even" },
    { 0x7F, "ZSEVI", "ZSEV", RRI, 0, 1, "Zero or set immediate if $Y even" },

    // 0x80..0x9F (Loads & GO)
    { 0x80, "LDB", "LDB", LDR, 1, 1, "Load signed byte M1[$Y+$Z]" },
    { 0x81, "LDBI", "LDB", LDI, 1, 1, "Load signed byte M1[$Y+Z]" },
    { 0x82, "LDBU", "LDBU", LDR, 1, 1, "Load unsigned byte M1[$Y+$Z]" },
    { 0x83, "LDBUI", "LDBU", LDI, 1, 1, "Load unsigned byte M1[$Y+Z]" },
    { 0x84, "LDW", "LDW", LDR, 1, 1, "Load signed wyde M2[$Y+$Z]" },
    { 0x85, "LDWI", "LDW", LDI, 1, 1, "Load signed wyde M2[$Y+Z]" },
    { 0x86, "LDWU", "LDWU", LDR, 1, 1, "Load unsigned wyde M2[$Y+$Z]" },
    { 0x87, "LDWUI", "LDWU", LDI, 1, 1, "Load unsigned wyde M2[$Y+Z]" },
    { 0x88, "LDT", "LDT", LDR, 1, 1, "Load signed tetra M4[$Y+$Z]" },
    { 0x89, "LDTI", "LDT", LDI, 1, 1, "Load signed tetra M4[$Y+Z]" },
    { 0x8A, "LDTU", "LDTU", LDR, 1, 1, "Load unsigned tetra M4[$Y+$Z]" },
    { 0x8B, "LDTUI", "LDTU", LDI, 1, 1, "Load unsigned tetra M4[$Y+Z]" },
    { 0x8C, "LDO", "LDO", LDR, 1, 1, "Load octa M8[$Y+$Z]" },
    { 0x8D, "LDOI", "LDO", LDI, 1, 1, "Load octa M8[$Y+Z]" },
    { 0x8E, "LDOU", "LDOU", LDR, 1, 1, "Load unsigned octa M8[$Y+$Z]" },
    { 0x8F, "LDOUI", "LDOU", LDI, 1, 1, "Load unsigned octa M8[$Y+Z]" },

    { 0x90, "LDSF", "LDSF", LDR, 1, 1, "Load short float (32-bit -> double)" },
    { 0x91, "LDSFI", "LDSF", LDI, 1, 1, "Load short float immediate" },
    { 0x92, "LDHT", "LDHT", LDR, 1, 1, "Load high tetra M4[$Y+$Z] << 32" },
    { 0x93, "LDHTI", "LDHT", LDI, 1, 1, "Load high tetra immediate" },
    { 0x94, "CSWAP", "CSWAP", LDR | MM_OPF_X_REG, 2, 2, "Compare M8[$Y+$Z] with rP and swap with $X" },
    { 0x95, "CSWAPI", "CSWAP", LDI | MM_OPF_X_REG, 2, 2, "Compare-and-swap immediate" },
    { 0x96, "LDUNC", "LDUNC", LDR, 1, 1, "Load octa uncached" },
    { 0x97, "LDUNCI", "LDUNC", LDI, 1, 1, "Load octa uncached immediate" },
    { 0x98, "LDVTS", "LDVTS", LDR, 0, 1, "Load virtual translation status" },
    { 0x99, "LDVTSI", "LDVTS", LDI, 0, 1, "Load virtual translation status immediate" },
    { 0x9A, "PRELD", "PRELD", MM_OPF_Y_REG | MM_OPF_Z_REG | MM_OPF_MEM_ADDR, 0, 1, "Preload data cache" },
    { 0x9B, "PRELDI", "PRELD", MM_OPF_Y_REG | MM_OPF_Z_IMM | MM_OPF_MEM_ADDR, 0, 1, "Preload data cache immediate" },
    { 0x9C, "PREGO", "PREGO", MM_OPF_Y_REG | MM_OPF_Z_REG | MM_OPF_MEM_ADDR, 0, 1, "Prefetch to go" },
    { 0x9D, "PREGOI", "PREGO", MM_OPF_Y_REG | MM_OPF_Z_IMM | MM_OPF_MEM_ADDR, 0, 1, "Prefetch to go immediate" },
    { 0x9E, "GO", "GO", LDR, 0, 3, "Go to $Y+$Z, save next PC in $X" },
    { 0x9F, "GOI", "GO", LDI, 0, 3, "Go to $Y+Z, save next PC in $X" },

    // 0xA0..0xBF (Stores & PUSHGO)
    { 0xA0, "STB", "STB", STR, 1, 1, "Store signed byte $X -> M1[$Y+$Z] (overflow V)" },
    { 0xA1, "STBI", "STB", STI, 1, 1, "Store signed byte immediate" },
    { 0xA2, "STBU", "STBU", STR, 1, 1, "Store unsigned byte $X -> M1[$Y+$Z]" },
    { 0xA3, "STBUI", "STBU", STI, 1, 1, "Store unsigned byte immediate" },
    { 0xA4, "STW", "STW", STR, 1, 1, "Store signed wyde $X -> M2[$Y+$Z] (overflow V)" },
    { 0xA5, "STWI", "STW", STI, 1, 1, "Store signed wyde immediate" },
    { 0xA6, "STWU", "STWU", STR, 1, 1, "Store unsigned wyde $X -> M2[$Y+$Z]" },
    { 0xA7, "STWUI", "STWU", STI, 1, 1, "Store unsigned wyde immediate" },
    { 0xA8, "STT", "STT", STR, 1, 1, "Store signed tetra $X -> M4[$Y+$Z] (overflow V)" },
    { 0xA9, "STTI", "STT", STI, 1, 1, "Store signed tetra immediate" },
    { 0xAA, "STTU", "STTU", STR, 1, 1, "Store unsigned tetra $X -> M4[$Y+$Z]" },
    { 0xAB, "STTUI", "STTU", STI, 1, 1, "Store unsigned tetra immediate" },
    { 0xAC, "STO", "STO", STR, 1, 1, "Store octa $X -> M8[$Y+$Z]" },
    { 0xAD, "STOI", "STO", STI, 1, 1, "Store octa immediate" },
    { 0xAE, "STOU", "STOU", STR, 1, 1, "Store unsigned octa $X -> M8[$Y+$Z]" },
    { 0xAF, "STOUI", "STOU", STI, 1, 1, "Store unsigned octa immediate" },

    { 0xB0, "STSF", "STSF", STR, 1, 1, "Store short float (double -> 32-bit M4[$Y+$Z])" },
    { 0xB1, "STSFI", "STSF", STI, 1, 1, "Store short float immediate" },
    { 0xB2, "STHT", "STHT", STR, 1, 1, "Store high tetra ($X >> 32) -> M4[$Y+$Z]" },
    { 0xB3, "STHTI", "STHT", STI, 1, 1, "Store high tetra immediate" },
    { 0xB4, "STCO", "STCO", MM_OPF_Y_REG | MM_OPF_Z_REG | MM_OPF_MEM_ADDR, 1, 1,
      "Store constant byte X as octa M8[$Y+$Z]" },
    { 0xB5, "STCOI", "STCO", MM_OPF_Y_REG | MM_OPF_Z_IMM | MM_OPF_MEM_ADDR, 1, 1,
      "Store constant byte X as octa M8[$Y+Z]" },
    { 0xB6, "STUNC", "STUNC", STR, 1, 1, "Store octa uncached" },
    { 0xB7, "STUNCI", "STUNC", STI, 1, 1, "Store octa uncached immediate" },
    { 0xB8, "SYNCD", "SYNCD", MM_OPF_Y_REG | MM_OPF_Z_REG | MM_OPF_MEM_ADDR, 0, 1, "Synchronize data cache" },
    { 0xB9, "SYNCDI", "SYNCD", MM_OPF_Y_REG | MM_OPF_Z_IMM | MM_OPF_MEM_ADDR, 0, 1,
      "Synchronize data cache immediate" },
    { 0xBA, "PREST", "PREST", MM_OPF_Y_REG | MM_OPF_Z_REG | MM_OPF_MEM_ADDR, 0, 1, "Prestore data cache" },
    { 0xBB, "PRESTI", "PREST", MM_OPF_Y_REG | MM_OPF_Z_IMM | MM_OPF_MEM_ADDR, 0, 1, "Prestore data cache immediate" },
    { 0xBC, "SYNCID", "SYNCID", MM_OPF_Y_REG | MM_OPF_Z_REG | MM_OPF_MEM_ADDR, 0, 1,
      "Synchronize instructions & data" },
    { 0xBD, "SYNCIDI", "SYNCID", MM_OPF_Y_REG | MM_OPF_Z_IMM | MM_OPF_MEM_ADDR, 0, 1,
      "Synchronize instructions & data immediate" },
    { 0xBE, "PUSHGO", "PUSHGO", LDR, 0, 3, "Push registers $0..$X and go to $Y+$Z (rJ=@+4)" },
    { 0xBF, "PUSHGOI", "PUSHGO", LDI, 0, 3, "Push registers $0..$X and go to $Y+Z (rJ=@+4)" },

    // 0xC0..0xDF (Bitwise, Bytewise & Matrix)
    { 0xC0, "OR", "OR", RRR, 0, 1, "Bitwise OR ($Y | $Z)" },
    { 0xC1, "ORI", "OR", RRI, 0, 1, "Bitwise OR immediate ($Y | Z)" },
    { 0xC2, "ORN", "ORN", RRR, 0, 1, "Bitwise OR-NOT ($Y | ~$Z)" },
    { 0xC3, "ORNI", "ORN", RRI, 0, 1, "Bitwise OR-NOT immediate ($Y | ~Z)" },
    { 0xC4, "NOR", "NOR", RRR, 0, 1, "Bitwise NOR (~($Y | $Z))" },
    { 0xC5, "NORI", "NOR", RRI, 0, 1, "Bitwise NOR immediate (~($Y | Z))" },
    { 0xC6, "XOR", "XOR", RRR, 0, 1, "Bitwise XOR ($Y ^ $Z)" },
    { 0xC7, "XORI", "XOR", RRI, 0, 1, "Bitwise XOR immediate ($Y ^ Z)" },
    { 0xC8, "AND", "AND", RRR, 0, 1, "Bitwise AND ($Y & $Z)" },
    { 0xC9, "ANDI", "AND", RRI, 0, 1, "Bitwise AND immediate ($Y & Z)" },
    { 0xCA, "ANDN", "ANDN", RRR, 0, 1, "Bitwise AND-NOT ($Y & ~$Z)" },
    { 0xCB, "ANDNI", "ANDN", RRI, 0, 1, "Bitwise AND-NOT immediate ($Y & ~Z)" },
    { 0xCC, "NAND", "NAND", RRR, 0, 1, "Bitwise NAND (~($Y & $Z))" },
    { 0xCD, "NANDI", "NAND", RRI, 0, 1, "Bitwise NAND immediate (~($Y & Z))" },
    { 0xCE, "NXOR", "NXOR", RRR, 0, 1, "Bitwise NXOR (~($Y ^ $Z))" },
    { 0xCF, "NXORI", "NXOR", RRI, 0, 1, "Bitwise NXOR immediate (~($Y ^ Z))" },

    { 0xD0, "BDIF", "BDIF", RRR, 0, 1, "Byte difference (saturating max(0, yi - zi))" },
    { 0xD1, "BDIFI", "BDIF", RRI, 0, 1, "Byte difference immediate" },
    { 0xD2, "WDIF", "WDIF", RRR, 0, 1, "Wyde difference (saturating)" },
    { 0xD3, "WDIFI", "WDIF", RRI, 0, 1, "Wyde difference immediate" },
    { 0xD4, "TDIF", "TDIF", RRR, 0, 1, "Tetra difference (saturating)" },
    { 0xD5, "TDIFI", "TDIF", RRI, 0, 1, "Tetra difference immediate" },
    { 0xD6, "ODIF", "ODIF", RRR, 0, 1, "Octa difference (saturating)" },
    { 0xD7, "ODIFI", "ODIF", RRI, 0, 1, "Octa difference immediate" },
    { 0xD8, "MUX", "MUX", RRR, 0, 1, "Bitwise multiplex (($Y & rM) | ($Z & ~rM))" },
    { 0xD9, "MUXI", "MUX", RRI, 0, 1, "Bitwise multiplex immediate" },
    { 0xDA, "SADD", "SADD", RRR, 0, 1, "Sideways add (popcount of $Y & ~$Z)" },
    { 0xDB, "SADDI", "SADD", RRI, 0, 1, "Sideways add immediate (popcount of $Y & ~Z)" },
    { 0xDC, "MOR", "MOR", RRR, 0, 1, "Multiple OR (8x8 boolean matrix product)" },
    { 0xDD, "MORI", "MOR", RRI, 0, 1, "Multiple OR immediate" },
    { 0xDE, "MXOR", "MXOR", RRR, 0, 1, "Multiple XOR (8x8 GF(2) matrix product)" },
    { 0xDF, "MXORI", "MXOR", RRI, 0, 1, "Multiple XOR immediate" },

    // 0xE0..0xEF (Wyde Immediate Constants)
    { 0xE0, "SETH", "SETH", WYM, 0, 1, "Set high wyde ($X = YZ << 48)" },
    { 0xE1, "SETMH", "SETMH", WYM, 0, 1, "Set medium high wyde ($X = YZ << 32)" },
    { 0xE2, "SETML", "SETML", WYM, 0, 1, "Set medium low wyde ($X = YZ << 16)" },
    { 0xE3, "SETL", "SETL", WYM, 0, 1, "Set low wyde ($X = YZ)" },
    { 0xE4, "INCH", "INCH", WYO, 0, 1, "Increase by high wyde ($X += YZ << 48)" },
    { 0xE5, "INCMH", "INCMH", WYO, 0, 1, "Increase by medium high wyde ($X += YZ << 32)" },
    { 0xE6, "INCML", "INCML", WYO, 0, 1, "Increase by medium low wyde ($X += YZ << 16)" },
    { 0xE7, "INCL", "INCL", WYO, 0, 1, "Increase by low wyde ($X += YZ)" },
    { 0xE8, "ORH", "ORH", WYO, 0, 1, "Bitwise OR with high wyde ($X |= YZ << 48)" },
    { 0xE9, "ORMH", "ORMH", WYO, 0, 1, "Bitwise OR with medium high wyde" },
    { 0xEA, "ORML", "ORML", WYO, 0, 1, "Bitwise OR with medium low wyde" },
    { 0xEB, "ORL", "ORL", WYO, 0, 1, "Bitwise OR with low wyde ($X |= YZ)" },
    { 0xEC, "ANDNH", "ANDNH", WYO, 0, 1, "Bitwise AND-NOT high wyde" },
    { 0xED, "ANDNMH", "ANDNMH", WYO, 0, 1, "Bitwise AND-NOT medium high wyde" },
    { 0xEE, "ANDNML", "ANDNML", WYO, 0, 1, "Bitwise AND-NOT medium low wyde" },
    { 0xEF, "ANDNL", "ANDNL", WYO, 0, 1, "Bitwise AND-NOT low wyde" },

    // 0xF0..0xFF (Control, Register Stack & System)
    { 0xF0, "JMP", "JMP", MM_OPF_REL_XYZ, 0, 1, "Unconditional relative jump forward (@ + 4*XYZ)" },
    { 0xF1, "JMPB", "JMP", MM_OPF_REL_XYZ, 0, 1, "Unconditional relative jump backward" },
    { 0xF2, "PUSHJ", "PUSHJ", MM_OPF_X_DEST | MM_OPF_REL_YZ, 0, 1, "Push local registers & jump forward (rJ=@+4)" },
    { 0xF3, "PUSHJB", "PUSHJ", MM_OPF_X_DEST | MM_OPF_REL_YZ, 0, 1, "Push local registers & jump backward (rJ=@+4)" },
    { 0xF4, "GETA", "GETA", MM_OPF_X_DEST | MM_OPF_REL_YZ, 0, 1, "Get relative address forward ($X = @ + 4*YZ)" },
    { 0xF5, "GETAB", "GETA", MM_OPF_X_DEST | MM_OPF_REL_YZ, 0, 1, "Get relative address backward" },
    { 0xF6, "PUT", "PUT", SPC, 0, 1, "Put $Z into special register X" },
    { 0xF7, "PUTI", "PUT", SPC, 0, 1, "Put immediate Z into special register X" },
    { 0xF8, "POP", "POP", SPC, 0, 3, "Pop register stack returning X values to rJ + 4*YZ" },
    { 0xF9, "RESUME", "RESUME", SPC, 0, 5, "Resume execution after trip (Z=0) or trap (Z=1)" },
    { 0xFA, "SAVE", "SAVE", SPC, 20, 1, "Save full process context to stack, top -> $X" },
    { 0xFB, "UNSAVE", "UNSAVE", SPC, 20, 1, "Restore full process context from $Z" },
    { 0xFC, "SYNC", "SYNC", SPC, 0, 1, "Synchronize memory/pipeline" },
    { 0xFD, "SWYM", "SWYM", SPC, 0, 1, "Sympathize with your machinery (no-op)" },
    { 0xFE, "GET", "GET", SPC, 0, 1, "Get special register Z into $X" },
    { 0xFF, "TRIP", "TRIP", SPC, 0, 5, "User-mode trip to handler #00 (rW=@+4, rB=$255)" }
};

#undef RRR
#undef RRI
#undef RIR
#undef RII
#undef BR
#undef LDR
#undef LDI
#undef STR
#undef STI
#undef WYM
#undef WYO
#undef SPC

static const char* _RoundModeName(uint8_t y)
{
    switch (y)
    {
        case 1:
            return "ROUND_OFF";
        case 2:
            return "ROUND_UP";
        case 3:
            return "ROUND_DOWN";
        case 4:
            return "ROUND_NEAR";
        default:
            return nullptr;
    }
}

static const char* _TrapServiceName(uint8_t y)
{
    switch (y)
    {
        case 0:
            return "Halt";
        case 1:
            return "Fopen";
        case 2:
            return "Fclose";
        case 3:
            return "Fread";
        case 4:
            return "Fgets";
        case 5:
            return "Fgetws";
        case 6:
            return "Fwrite";
        case 7:
            return "Fputs";
        case 8:
            return "Fputws";
        case 9:
            return "Fseek";
        case 10:
            return "Ftell";
        default:
            return nullptr;
    }
}

static const char* _HandleName(uint8_t z)
{
    switch (z)
    {
        case 0:
            return "StdIn";
        case 1:
            return "StdOut";
        case 2:
            return "StdErr";
        default:
            return nullptr;
    }
}

static MMString _FmtTarget(uint64_t target, MMSymLookupFn symFn, void* ud)
{
    MMString name;
    if (symFn && symFn(target, &name, ud) && !name.IsEmpty())
    {
        return name;
    }
    char buf[32];
    std::snprintf(buf, sizeof(buf), "#%llx", (unsigned long long)target);
    return MMString(buf);
}

}  // namespace

const MMOpcodeInfo& MMOpcodes::Get(uint8_t opcode)
{
    return kOpcodes[opcode];
}

const char* MMOpcodes::SpecialRegName(uint8_t regIdx)
{
    if (regIdx < 32) return kSpecialNames[regIdx];
    return "r?";
}

int32_t MMOpcodes::FindSpecialReg(const char* name)
{
    if (!name || name[0] != 'r') return -1;
    for (int32_t i = 0; i < 32; ++i)
    {
        if (std::strcmp(name, kSpecialNames[i]) == 0)
        {
            return i;
        }
    }
    return -1;
}

MMString MMOpcodes::FormatHex64(uint64_t v)
{
    char buf[24];
    std::snprintf(buf, sizeof(buf), "%016llx", (unsigned long long)v);
    return MMString(buf);
}

MMString MMOpcodes::FormatHex32(uint32_t v)
{
    char buf[16];
    std::snprintf(buf, sizeof(buf), "%08x", (unsigned int)v);
    return MMString(buf);
}

MMString MMOpcodes::Disassemble(uint64_t loc, uint32_t tetra, MMSymLookupFn symFn, void* ud)
{
    uint8_t op = (uint8_t)((tetra >> 24) & 0xFFU);
    uint8_t x = (uint8_t)((tetra >> 16) & 0xFFU);
    uint8_t y = (uint8_t)((tetra >> 8) & 0xFFU);
    uint8_t z = (uint8_t)(tetra & 0xFFU);
    uint16_t yz = (uint16_t)(tetra & 0xFFFFU);
    uint32_t xyz = tetra & 0x00FFFFFFU;

    const MMOpcodeInfo& info = kOpcodes[op];
    char buf[160];

    // Special convenience display for ORI $X,$Y,0 -> SET $X,$Y
    if (op == 0xC1 && z == 0)
    {
        std::snprintf(buf, sizeof(buf), "SET     $%u,$%u", (unsigned)x, (unsigned)y);
        return MMString(buf);
    }

    // Special opcodes
    if (op == 0x00)  // TRAP
    {
        const char* svc = _TrapServiceName(y);
        const char* hnd = (y >= 1 && y <= 10) ? _HandleName(z) : nullptr;
        if (x == 0 && svc && hnd)
            std::snprintf(buf, sizeof(buf), "TRAP    0,%s,%s", svc, hnd);
        else if (x == 0 && svc)
            std::snprintf(buf, sizeof(buf), "TRAP    0,%s,%u", svc, (unsigned)z);
        else
            std::snprintf(buf, sizeof(buf), "TRAP    %u,%u,%u", (unsigned)x, (unsigned)y, (unsigned)z);
        return MMString(buf);
    }
    if (op == 0xFF)  // TRIP
    {
        std::snprintf(buf, sizeof(buf), "TRIP    %u,%u,%u", (unsigned)x, (unsigned)y, (unsigned)z);
        return MMString(buf);
    }
    if (op == 0xFE)  // GET
    {
        if (y == 0 && z < 32)
            std::snprintf(buf, sizeof(buf), "GET     $%u,%s", (unsigned)x, kSpecialNames[z]);
        else
            std::snprintf(buf, sizeof(buf), "GET     $%u,%u,%u", (unsigned)x, (unsigned)y, (unsigned)z);
        return MMString(buf);
    }
    if (op == 0xF6 || op == 0xF7)  // PUT / PUTI
    {
        if (y == 0 && x < 32)
        {
            if (op == 0xF6)
                std::snprintf(buf, sizeof(buf), "PUT     %s,$%u", kSpecialNames[x], (unsigned)z);
            else
                std::snprintf(buf, sizeof(buf), "PUT     %s,%u", kSpecialNames[x], (unsigned)z);
        }
        else
        {
            std::snprintf(buf, sizeof(buf), "%-7s %u,%u,%u", info.name, (unsigned)x, (unsigned)y, (unsigned)z);
        }
        return MMString(buf);
    }
    if (op == 0xF8)  // POP
    {
        std::snprintf(buf, sizeof(buf), "POP     %u,%u", (unsigned)x, (unsigned)yz);
        return MMString(buf);
    }
    if (op == 0xF9)  // RESUME
    {
        std::snprintf(buf, sizeof(buf), "RESUME  %u", (unsigned)z);
        return MMString(buf);
    }
    if (op == 0xFA)  // SAVE
    {
        std::snprintf(buf, sizeof(buf), "SAVE    $%u,%u", (unsigned)x, (unsigned)yz);
        return MMString(buf);
    }
    if (op == 0xFB)  // UNSAVE
    {
        std::snprintf(buf, sizeof(buf), "UNSAVE  $%u", (unsigned)z);
        return MMString(buf);
    }
    if (op == 0xFC || op == 0xFD)  // SYNC / SWYM
    {
        if (xyz == 0)
            std::snprintf(buf, sizeof(buf), "%s", info.baseName);
        else
            std::snprintf(buf, sizeof(buf), "%-7s %u,%u,%u", info.baseName, (unsigned)x, (unsigned)y, (unsigned)z);
        return MMString(buf);
    }

    // Relative 24-bit jump (JMP / JMPB)
    if (info.flags & MM_OPF_REL_XYZ)
    {
        int64_t rel = (op & 1) ? ((int64_t)xyz - (1LL << 24)) : (int64_t)xyz;
        uint64_t target = loc + (uint64_t)(rel * 4LL);
        MMString tStr = _FmtTarget(target, symFn, ud);
        std::snprintf(buf, sizeof(buf), "JMP     %s", tStr.GetStr());
        return MMString(buf);
    }

    // Relative 16-bit (Branches, PUSHJ, GETA)
    if (info.flags & MM_OPF_REL_YZ)
    {
        int64_t rel = (op & 1) ? ((int64_t)yz - 65536LL) : (int64_t)yz;
        uint64_t target = loc + (uint64_t)(rel * 4LL);
        MMString tStr = _FmtTarget(target, symFn, ud);
        std::snprintf(buf, sizeof(buf), "%-7s $%u,%s", info.baseName, (unsigned)x, tStr.GetStr());
        return MMString(buf);
    }

    // Wyde immediate (SETH..ANDNL)
    if (info.flags & MM_OPF_WYDE_YZ)
    {
        std::snprintf(buf, sizeof(buf), "%-7s $%u,#%04x", info.baseName, (unsigned)x, (unsigned)yz);
        return MMString(buf);
    }

    // STCO / PRELD / PREGO / SYNCD / PREST / SYNCID (X is immediate byte)
    if (op == 0xB4 || op == 0xB5 || op == 0x9A || op == 0x9B || op == 0x9C || op == 0x9D || op == 0xB8 || op == 0xB9 ||
        op == 0xBA || op == 0xBB || op == 0xBC || op == 0xBD)
    {
        if (info.flags & MM_OPF_Z_IMM)
            std::snprintf(buf, sizeof(buf), "%-7s %u,$%u,%u", info.baseName, (unsigned)x, (unsigned)y, (unsigned)z);
        else
            std::snprintf(buf, sizeof(buf), "%-7s %u,$%u,$%u", info.baseName, (unsigned)x, (unsigned)y,
                              (unsigned)z);
        return MMString(buf);
    }

    // Unary float/convert ops with rounding mode Y (FIX, FIXU, FLOT*, SFLOT*, FSQRT, FINT)
    if (op == 0x05 || op == 0x07 || (op >= 0x08 && op <= 0x0F) || op == 0x15 || op == 0x17)
    {
        const char* rName = _RoundModeName(y);
        if (info.flags & MM_OPF_Z_IMM)
        {
            if (y == 0)
                std::snprintf(buf, sizeof(buf), "%-7s $%u,%u", info.baseName, (unsigned)x, (unsigned)z);
            else if (rName)
                std::snprintf(buf, sizeof(buf), "%-7s $%u,%s,%u", info.baseName, (unsigned)x, rName, (unsigned)z);
            else
                std::snprintf(buf, sizeof(buf), "%-7s $%u,%u,%u", info.baseName, (unsigned)x, (unsigned)y,
                                  (unsigned)z);
        }
        else
        {
            if (y == 0)
                std::snprintf(buf, sizeof(buf), "%-7s $%u,$%u", info.baseName, (unsigned)x, (unsigned)z);
            else if (rName)
                std::snprintf(buf, sizeof(buf), "%-7s $%u,%s,$%u", info.baseName, (unsigned)x, rName, (unsigned)z);
            else
                std::snprintf(buf, sizeof(buf), "%-7s $%u,%u,$%u", info.baseName, (unsigned)x, (unsigned)y,
                                  (unsigned)z);
        }
        return MMString(buf);
    }

    // Standard 3-operand instructions
    if (info.flags & MM_OPF_Y_IMM)
    {
        if (info.flags & MM_OPF_Z_IMM)
            std::snprintf(buf, sizeof(buf), "%-7s $%u,%u,%u", info.baseName, (unsigned)x, (unsigned)y, (unsigned)z);
        else
            std::snprintf(buf, sizeof(buf), "%-7s $%u,%u,$%u", info.baseName, (unsigned)x, (unsigned)y,
                              (unsigned)z);
    }
    else if (info.flags & MM_OPF_Z_IMM)
    {
        std::snprintf(buf, sizeof(buf), "%-7s $%u,$%u,%u", info.baseName, (unsigned)x, (unsigned)y, (unsigned)z);
    }
    else
    {
        std::snprintf(buf, sizeof(buf), "%-7s $%u,$%u,$%u", info.baseName, (unsigned)x, (unsigned)y, (unsigned)z);
    }
    return MMString(buf);
}

MMString MMOpcodes::ExportIsaReferenceJson()
{
    MMString j("[");
    bool first = true;
    for (int32_t i = 0; i < 256; ++i)
    {
        const MMOpcodeInfo& info = kOpcodes[i];
        // Deduplicate immediate/backward pairs in reference list while keeping opcode range
        if (i > 0 && std::strcmp(info.baseName, kOpcodes[i - 1].baseName) == 0)
        {
            continue;
        }
        if (!first) j.Append(",");
        first = false;
        char hexBuf[16];
        bool hasPair = (i + 1 < 256 && std::strcmp(info.baseName, kOpcodes[i + 1].baseName) == 0);
        if (hasPair)
            std::snprintf(hexBuf, sizeof(hexBuf), "#%02X/#%02X", (unsigned)i, (unsigned)(i + 1));
        else
            std::snprintf(hexBuf, sizeof(hexBuf), "#%02X", (unsigned)i);

        j.Append("{\"hex\":\"");
        j.Append(hexBuf);
        j.Append("\",\"op\":\"");
        j.Append(MMJson::Esc(info.baseName));
        j.Append("\",\"mems\":");
        j.Append(MMJson::Num((int32_t)info.mems));
        j.Append(",\"oops\":");
        j.Append(MMJson::Num((int32_t)info.oops));
        j.Append(",\"desc\":\"");
        j.Append(MMJson::Esc(info.summary));
        j.Append("\"}");
    }
    j.Append("]");
    return j;
}
