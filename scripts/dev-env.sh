#!/usr/bin/env sh

prepend_path() {
  var_name="$1"
  new_entry="$2"
  eval "current_value=\${$var_name:-}"

  case ":$current_value:" in
    *":$new_entry:"*) ;;
    *)
      if [ -n "$current_value" ]; then
        eval "export $var_name=\"$new_entry:$current_value\""
      else
        eval "export $var_name=\"$new_entry\""
      fi
      ;;
  esac
}

prepend_path PKG_CONFIG_PATH "$HOME/.local/lib/pkgconfig"
prepend_path LD_LIBRARY_PATH "$HOME/.local/lib"
prepend_path PATH "$HOME/.local/bin"

printf 'PKG_CONFIG_PATH=%s\n' "$PKG_CONFIG_PATH"
printf 'LD_LIBRARY_PATH=%s\n' "$LD_LIBRARY_PATH"
printf 'PATH=%s\n' "$PATH"
