function luciole-update --description 'Update Luciole (luciole-git, AUR) if upstream has new commits'
    # luciole-update          build and install only if upstream main has moved
    # luciole-update --force  rebuild anyway
    set -l dir ~/.cache/aur/luciole-git
    set -l bold (set_color --bold)
    set -l dim (set_color brblack)
    set -l normal (set_color normal)

    # Get the AUR package (PKGBUILD) if missing, otherwise pull its updates
    if not test -d $dir/.git
        echo "$bold:: Cloning luciole-git from the AUR$normal"
        git clone https://aur.archlinux.org/luciole-git.git $dir; or return 1
    else
        git -C $dir pull --ff-only --quiet; or return 1
    end

    # Installed commit, from a version like 0.1.0.r638.g0c652b134
    set -l installed (pacman -Q luciole-git 2>/dev/null | string match -rg '\.g([0-9a-f]+)-[0-9.]+$')
    set -l upstream (git ls-remote https://github.com/noctalia-dev/luciole.git refs/heads/main | string sub -l 9)
    if test -z "$upstream"
        echo "Couldn't reach GitHub to check for updates" >&2
        return 1
    end

    if test "$installed" = "$upstream"; and not contains -- --force $argv
        echo "Luciole is up to date $dim($installed)$normal"
        return 0
    end

    if test -n "$installed"
        echo "$bold:: Updating Luciole$normal $dim$installed → $upstream$normal"
        # Short changelog, if the source clone from the last build is still there
        if test -d $dir/luciole
            git -C $dir/luciole fetch --quiet origin main 2>/dev/null
            and git -C $dir/luciole log --oneline --no-decorate $installed..FETCH_HEAD 2>/dev/null | head -15
        end
    else
        echo "$bold:: Installing Luciole$normal $dim($upstream)$normal"
    end

    # -s/-i: install deps and the package, --rmdeps: remove build deps after,
    # -c: delete src/ and pkg/ when done
    pushd $dir
    makepkg -sic --rmdeps
    set -l status_ $status
    rm -f $dir/*.pkg.tar.zst
    popd
    return $status_
end
