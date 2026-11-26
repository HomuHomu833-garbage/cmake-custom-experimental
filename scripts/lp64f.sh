# loongarch64 lp64f (single-float hardware, soft double): LLVM 23 crashes
# selecting fptoui from double/long double to i32. Route each conversion
# zig and the cmake sources hit through 64 bits.

lp64f_fix_zig() {
  sed -i 's/^\t\t\*z = y;$/\t\t*z = (uint64_t)y;/' /opt/zig/lib/libc/musl/src/stdio/vfprintf.c
  perl -0pi -e 's/(const low_to_high: \[limbs_len\]u32 = \@bitCast\()\@as\(I, \@intFromFloat\(a\)\)\);/$1if (signedness == .unsigned and limbs_len == 1)\n                \@as(I, \@truncate(\@as(u64, \@intFromFloat(a))))\n            else\n                \@as(I, \@intFromFloat(a)));/' \
    /opt/zig/lib/compiler_rt/int_from_float.zig
}

lp64f_fix_openssl() {
  sed -i 's/(uint32_t)d\b/(uint32_t)(uint64_t)d/g' "$1/crypto/params.c"
  perl -0pi -e 's/(int OSSL_PARAM_set_double.*?\(uint32_t\))val/$1(uint64_t)val/s' "$1/crypto/params.c"
}

lp64f_fix_cmake() {
  sed -i 's/(unsigned)((double)nbSamples \* splitPoint)/(unsigned)(unsigned long long)((double)nbSamples * splitPoint)/' \
    "$1/Utilities/cmzstd/lib/dictBuilder/cover.c" "$1/Utilities/cmzstd/lib/dictBuilder/fastcover.c"
  sed -i 's/return UInt(value_.real_);/return UInt(LargestUInt(value_.real_));/' \
    "$1/Utilities/cmjsoncpp/src/lib_json/json_value.cpp"
  perl -0pi -e 's/return std::chrono::duration_cast<std::chrono::duration<T, std::ratio<1>>>\(\n\s*duration\)\n\s*\.count\(\);/return static_cast<T>(\n    std::chrono::duration_cast<std::chrono::duration<long long, std::ratio<1>>>(\n      duration)\n      .count());/' \
    "$1/Source/cmDuration.cxx"
  sed -i 's/static_cast<unsigned int>(total \* 1000)/static_cast<unsigned int>(static_cast<unsigned long long>(total * 1000))/' \
    "$1/Source/cmcmd.cxx"
}
