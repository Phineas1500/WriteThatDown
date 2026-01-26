// Force the linker to include XNNPACKBackend.o from the static library
// This ensures the static initializer runs and registers the XNNPACK backend

namespace executorch {
namespace backends {
    class XnnpackBackend;
}
}

// Reference a symbol from XNNPACKBackend.o to force linkage
// The constructor is the simplest symbol to reference
extern "C" {
    // Mangled name for executorch::backends::XnnpackBackend::XnnpackBackend()
    extern void _ZN10executorch8backends14XnnpackBackendC2Ev();
}

__attribute__((used, visibility("default")))
void* _forceXnnpackBackendLinkage() {
    return reinterpret_cast<void*>(&_ZN10executorch8backends14XnnpackBackendC2Ev);
}
