// Force the linker to include optimized kernels from kernels_optimized static library
// This file just needs to exist to trigger the static library inclusion
// The actual operator registration happens via static initializers

// Empty - the -all_load flag should handle inclusion
// This file exists as a placeholder in case we need to force specific symbols later
