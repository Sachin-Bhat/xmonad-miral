#ifndef XMONAD_MIRAL_MIRAL_HOST_H
#define XMONAD_MIRAL_MIRAL_HOST_H

#include "HaskellModel.h"
#include "xmonad_miral_model.h"

#include <memory>

int run_miral_host(int argc, char** argv, std::shared_ptr<HaskellModel> const& model);

extern "C" int xm_host_run(int argc, char** argv, xm_model_handle model_handle) noexcept;

#endif
