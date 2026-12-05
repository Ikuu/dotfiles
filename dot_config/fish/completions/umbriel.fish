# fish completion for umbriel: installed by packages, or load it with
#   umbriel completions fish | source
function __umbriel_complete
    set -l tokens (commandline -opc)
    # `-o` unescapes the tokens it returns, so the token under the cursor needs the same treatment before it reaches
    # `umbriel complete`, whose values may carry the space the shell escaped.
    set -l current (string unescape -- (commandline -ct))
    set -l lines (umbriel complete -- $tokens[2..-1] $current 2>/dev/null)
    set -l code $status
    if test $code -eq 2
        __fish_complete_path $current
        return
    end
    if test $code -eq 3
        __fish_complete_command $current
        return
    end
    for line in $lines
        set -l parts (string split -m1 \t -- $line)
        if test (count $parts) -gt 1
            printf '%s\t%s\n' $parts[1] $parts[2]
        else
            printf '%s\n' $parts[1]
        end
    end
end
complete -c umbriel -f -a '(__umbriel_complete)'
