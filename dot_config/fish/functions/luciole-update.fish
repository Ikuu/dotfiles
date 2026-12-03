function luciole-update --description 'Update Luciole (luciole-git, AUR): show what changed since the installed version, then build'
    # luciole-update          list changes since the installed version, ask, then build and install
    # luciole-update --check  only list the changes
    # luciole-update --all    also list docs/i18n/CI/style commits
    # luciole-update --yes    don't ask before building
    # luciole-update --force  rebuild even if already up to date
    argparse c/check a/all y/yes f/force h/help -- $argv; or return 1
    if set -q _flag_help
        functions luciole-update | string match -r '^\s+# luciole-update.*' | string trim | string sub -s 3
        return 0
    end

    set -l dir ~/.cache/aur/luciole-git
    set -l mirror $dir/luciole # makepkg's git mirror of the source; it reuses it when building
    set -l url https://github.com/noctalia-dev/luciole
    set -l bold (set_color --bold)
    set -l dim (set_color brblack)
    set -l green (set_color green)
    set -l yellow (set_color yellow)
    set -l cyan (set_color cyan)
    set -l normal (set_color normal)

    # AUR package (PKGBUILD): clone if missing, otherwise pull
    if not test -d $dir/.git
        echo "$bold:: Cloning luciole-git from the AUR$normal"
        git clone --quiet https://aur.archlinux.org/luciole-git.git $dir; or return 1
    else
        git -C $dir pull --ff-only --quiet; or return 1
    end

    # Source: a bare mirror in the same layout makepkg uses, so the history is always available
    if not test -d $mirror
        echo "$dim:: Fetching Luciole's history (first run)$normal"
        git clone --quiet --mirror $url.git $mirror; or return 1
    else
        git -C $mirror fetch --quiet --prune; or begin
            echo "Couldn't reach GitHub to check for updates" >&2
            return 1
        end
    end

    # Installed commit, from a version like 0.1.0.r638.g0c652b134-1
    set -l installed (pacman -Q luciole-git 2>/dev/null | string match -rg '\.g([0-9a-f]+)-[0-9.]+$')
    set -l upstream (git -C $mirror rev-parse --short=9 main)

    if test "$installed" = "$upstream"
        echo "Luciole is up to date $dim($installed)$normal"
        set -q _flag_force; or return 0
    else if test -n "$installed"
        set -l total (git -C $mirror rev-list --count --no-merges $installed..main 2>/dev/null)
        if test -z "$total"
            echo "$yellow""Installed commit $installed isn't in upstream history; can't list changes$normal"
        else
            set -l date (git -C $mirror log -1 --format=%cs $installed)
            set -l noun commits
            test "$total" = 1; and set noun commit
            echo "$bold:: Luciole: $total new $noun$normal $dim($installed from $date → $upstream)$normal"
            __luciole_update_changes $mirror $installed (set -q _flag_all; and echo 1)
            echo "$dim   Full diff: $url/compare/$installed...$upstream$normal"
        end
    else
        echo "$bold:: Luciole isn't installed yet$normal $dim(latest: $upstream)$normal"
    end

    set -q _flag_check; and return 0

    if not set -q _flag_yes
        echo
        read -l -P "Build and install? [Y/n] " answer; or return 1
        if string match -qi -- 'n*' $answer
            return 0
        end
    end

    # -s/-i: install deps and the package, --rmdeps: remove build deps after,
    # -c: delete src/ and pkg/ when done
    pushd $dir
    makepkg -sic --rmdeps
    set -l result $status
    rm -f $dir/*.pkg.tar.zst
    popd
    return $result
end

function __luciole_update_changes --argument-names mirror from
    # Group conventional commits (feat/fix/perf/...) since $from, newest first
    set -l show_all $argv[3] # 1 with --all
    set -l dim (set_color brblack)
    set -l normal (set_color normal)
    set -l feat
    set -l fix
    set -l perf
    set -l other
    set -l other_kinds

    for line in (git -C $mirror log --no-merges --format='%s' $from..main)
        # Groups always participate (scope may be empty) so fish keeps all three
        set -l m (string match -rg '^([A-Za-z]+)((?:\([^)]*\))?)!?:\s*(.*)$' -- $line)
        set -l kind other
        set -l text $line
        if test (count $m) -ge 3
            set kind (string lower -- $m[1])
            set text $m[3]
            test -n "$m[2]"; and set text "$dim"(string trim -c '()' -- $m[2])":$normal $text"
        end
        switch $kind
            case feat
                set -a feat $text
            case fix
                set -a fix $text
            case perf
                set -a perf $text
            case '*'
                set -a other $text
                contains -- $kind $other_kinds; or set -a other_kinds $kind
        end
    end

    __luciole_update_group (set_color green)"New" $feat
    __luciole_update_group (set_color yellow)"Fixes" $fix
    __luciole_update_group (set_color cyan)"Performance" $perf
    if test (count $other) -gt 0
        if test -n "$show_all"
            __luciole_update_group (set_color brblack)"Other" $other
        else
            echo "$dim   + "(count $other)" other ("(string join ', ' $other_kinds)"); --all to list them$normal"
        end
    end
end

function __luciole_update_group --argument-names title
    set -l items $argv[2..]
    test (count $items) -eq 0; and return
    set -l normal (set_color normal)
    set -l limit 25
    echo "   "(set_color --bold)"$title$normal ("(count $items)")"
    for item in $items[1..(math min $limit, (count $items))]
        echo "     • $item"
    end
    if test (count $items) -gt $limit
        echo (set_color brblack)"     … and "(math (count $items) - $limit)" more$normal"
    end
end
