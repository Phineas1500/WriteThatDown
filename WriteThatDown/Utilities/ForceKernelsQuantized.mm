// Force the linker to include quantized kernels from kernels_quantized static library
// This ensures the static initializers run and register quantized operators

extern "C" {
    // Mangled name for quantized_embedding_xbit_out
    extern void _ZN5torch8executor6native28quantized_embedding_xbit_outERN10executorch7runtime20KernelRuntimeContextERKNS3_7etensor6TensorES9_RKNSt3__18optionalIS7_EExxS9_RS7_i();
}

__attribute__((used, visibility("default")))
void* _forceKernelsQuantizedLinkage() {
    return reinterpret_cast<void*>(&_ZN5torch8executor6native28quantized_embedding_xbit_outERN10executorch7runtime20KernelRuntimeContextERKNS3_7etensor6TensorES9_RKNSt3__18optionalIS7_EExxS9_RS7_i);
}
