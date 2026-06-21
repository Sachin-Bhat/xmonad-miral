#ifndef XMONAD_MIRAL_HASKELL_RUNTIME_H
#define XMONAD_MIRAL_HASKELL_RUNTIME_H

class HaskellRuntime
{
public:
    HaskellRuntime(int& argc, char**& argv);
    ~HaskellRuntime();

    HaskellRuntime(HaskellRuntime const&) = delete;
    auto operator=(HaskellRuntime const&) -> HaskellRuntime& = delete;
};

#endif
