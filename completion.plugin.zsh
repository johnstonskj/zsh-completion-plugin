# -*- mode: sh; eval: (sh-set-shell "zsh") -*-
#
# @name: completion
# @brief: Setup Zsh core completion.
# @repository: https://github.com/johnstonskj/zsh-completion-plugin
# @version: 0.1.1
# @license: MIT AND Apache-2.0
#
# @description
#
# Long description TBD.
#

############################################################################
# @section Lifecycle
# @description Plugin lifecycle functions.
#

#
# @description 
#
# This function does the initialization of variables in the global variable
# `COMPLETION`. It also adds to `path` and `fpath` as necessary.
#
# @noargs
#
completion_plugin_init() {
    builtin emulate -L zsh

    typeset -g skip_global_compinit=1

    setopt COMPLETE_IN_WORD     # Complete from both ends of a word.
    setopt ALWAYS_TO_END        # Move cursor to the end of a completed word.
    setopt PATH_DIRS            # Perform path search even on command names with slashes.
    setopt AUTO_MENU            # Show completion menu on a successive tab press.
    setopt AUTO_LIST            # Automatically list choices on ambiguous completion.
    setopt AUTO_PARAM_SLASH     # If completed parameter is a directory, add a trailing slash.
    setopt EXTENDED_GLOB        # Needed for file modification glob modifiers with compinit.
    unsetopt MENU_COMPLETE      # Do not autoselect the first completion entry.
    unsetopt FLOW_CONTROL       # Disable start/stop characters in shell editor.

    # Load and initialize the completion system ignoring insecure directories with a
    # cache time of 20 hours, so it should almost always regenerate the first time a
    # shell is opened each day.
    autoload -Uz compinit

    local _comp_path="${ZSH_COMPDUMP}"

    # #q expands globs in conditional expressions
    if [[ $_comp_path(#qNmh-20) ]]; then
        # -C (skip function check) implies -i (skip security check).
        compinit -C -d "$_comp_path"
    else
        mkdir -p "$_comp_path:h"
        compinit -i -d "$_comp_path"
        # Keep $_comp_path younger than cache time even if it isn't regenerated.
        touch "$_comp_path"
    fi

    zmodload zsh/complist
    zmodload zsh/curses
    autoload -Uz colors && colors
}

############################################################################
# @section Public
# @description Public functions, aliases, and varibles.
#

# Builtin Zsh global
typeset -gA _comps

#
# @description Add a new directory to `fpath`.
#
# @arg $1 string The name of a plugin which will remember this path.
# @arg $2 path The path to add.
#
@completion_add_dir() {
    @zplugins_add_to_fpath "${1}" "${2}"
}
@zplugins_remember_fn completion @completion_add_dir

#
# @description Remove a new directory from `fpath`.
#
# @arg $1 string The name of a plugin which remembered this path.
# @arg $2 path The path to remove.
#
@completion_remove_dir() {
    @zplugins_remove_from_fpath "${1}" "${2}"
}
@zplugins_remember_fn completion @completion_remove_dir

#
# @description
#
# Generate a completion file in the plugin's `functions` directory where `$1` is the name of
# the plugin, the name of the command, and generator.
#
# @example
#    @completion_generate_local_file_from starship completion zsh
#
# @arg $1 string The name of the plugin, which is the name of the command, and name of the generator.
# @arg $2 list The arguments used when calling `$1` as a generator.
#
# @see @completion_generate_local_file
#
@completion_generate_local_file_from() {
    local name="${1}"
    shift 1
    local -a command_args=( $@ )

    @completion_generate_local_file "${name}" "${name}" "${name}" ${command_args[@]}
}

#
# @description
#
# Generate a completion file in the plugin's `functions` directory for the command named
# `$2`, using the command and arguments in `$3`.
#
# @example
#    @completion_generate_local_file \
#        starship \ # plugin name
#        starship \ # command name
#        starship completion zsh # command to generate completions
#
# @arg $1 string The plugin's name.
# @arg $2 string The name of the command for which completions are generated.
# @arg $3 list The command, and arguments, used to generate completions.
#
# @see @completion_generate_local_file_from
# 
@completion_generate_local_file() {
    local plugin_name="${1}"
    local command_name="${2}"
    shift 2
    local -a command_and_args=( $@ )

    local function_path="$(@zplugins_plugin_dir ${plugin_name})/functions"
    if [[ ! -d "${function_path}" ]]; then
        mkdir -p "${function_path}" > /dev/null 2>&1
    fi
    local completion_name="_${command_name}"
    local completion_file="${function_path}/${completion_name}"
    ${command_and_args[@]} > "${completion_file}"

    autoload -Uz "${completion_name}"
    compdef ${completion_name} ${command_name}

    @zplugins_remember_fn ${plugin_name} "${completion_name}"
}
@zplugins_remember_fn completion @completion_generate_local_file
