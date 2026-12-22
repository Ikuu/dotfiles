function fz --description 'Pick files with fzf (Tab for several) and open them in their default app'
    set -l files (fzf --multi --query="$argv")
    or return 0 # Esc: nothing picked
    for f in $files
        xdg-open $f
    end
end
