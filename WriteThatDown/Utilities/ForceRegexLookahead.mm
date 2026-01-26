// Force the linker to include regex_lookahead.o from the static library
// This ensures the static initializer runs and registers the PCRE2 fallback

#include <memory>
#include <string>

// Forward declare the symbol from regex_lookahead.cpp
namespace tokenizers {
    class IRegex;
    template<typename T> struct Result;
    extern Result<std::unique_ptr<IRegex>> create_fallback_regex(const std::string& pattern);
}

// This forces the linker to include the regex_lookahead.o object file
// The __attribute__((used)) prevents dead code elimination
__attribute__((used, visibility("default")))
void* _forceRegexLookaheadLinkage() {
    // Cast to void* to reference without calling
    return reinterpret_cast<void*>(&tokenizers::create_fallback_regex);
}
