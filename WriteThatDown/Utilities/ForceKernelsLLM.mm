// Force the linker to include LLM custom ops from kernels_llm static library
// This ensures the static initializers run and register SDPA + KV cache operators

extern "C" {
    // Mangled names for the SDPA and update_cache operators
    extern void _ZN5torch8executor6native22sdpa_with_kv_cache_outERN10executorch7runtime20KernelRuntimeContextERKNS3_7etensor6TensorES9_S9_RS7_SA_xxRKNSt3__18optionalIS7_EEdbNSC_IdEESA_();
    extern void _ZN5torch8executor6native16update_cache_outERN10executorch7runtime20KernelRuntimeContextERKNS3_7etensor6TensorERS7_xSA_();
    extern void _ZN5torch8executor6native12fallback_outERN10executorch7runtime20KernelRuntimeContextERKNS3_7etensor6TensorERS7_();
}

__attribute__((used, visibility("default")))
void* _forceKernelsLLMLinkage() {
    // Reference symbols to prevent dead code elimination
    volatile void* ptrs[] = {
        reinterpret_cast<void*>(&_ZN5torch8executor6native22sdpa_with_kv_cache_outERN10executorch7runtime20KernelRuntimeContextERKNS3_7etensor6TensorES9_S9_RS7_SA_xxRKNSt3__18optionalIS7_EEdbNSC_IdEESA_),
        reinterpret_cast<void*>(&_ZN5torch8executor6native16update_cache_outERN10executorch7runtime20KernelRuntimeContextERKNS3_7etensor6TensorERS7_xSA_),
        reinterpret_cast<void*>(&_ZN5torch8executor6native12fallback_outERN10executorch7runtime20KernelRuntimeContextERKNS3_7etensor6TensorERS7_),
    };
    return (void*)ptrs;
}
