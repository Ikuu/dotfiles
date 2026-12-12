function usage --description 'Show Claude Code and Azure Speech usage with gradient progress bars'
    # usage                 both, Claude first
    # usage -v              both, with Claude's "What's contributing" breakdown and Azure's daily list
    # usage claude [-v|--verbose|--raw]
    #                       Claude Code plan usage (--raw: the original /usage output)
    # usage azure [-v|--verbose|--refresh|--raw]
    #                       Azure Speech (F0) characters this month; cached 15 min, --refresh skips the cache
    switch "$argv[1]"
        case claude
            __usage_claude $argv[2..]
        case azure
            __usage_azure $argv[2..]
        case ''
            __usage_claude
            __usage_azure
        case -v --verbose
            __usage_claude --verbose
            __usage_azure --verbose
        case -h --help help
            echo "usage [-v] [claude|azure]   -v/--verbose: more detail   claude: --raw   azure: --refresh, --raw"
        case '*'
            echo "usage: unknown provider '$argv[1]' (claude or azure)" >&2
            return 1
    end
end

# ── Claude ────────────────────────────────────────────────────────────────────
function __usage_claude
    set -l verbose 0
    if contains -- "$argv[1]" -v --verbose
        set verbose 1
        set -e argv[1]
    end

    if set -q argv[1]
        if test "$argv[1]" = --raw
            claude -p "/usage" </dev/null
        else
            claude -p "/usage" $argv </dev/null
        end
        return
    end

    set -l out (claude -p "/usage" </dev/null 2>&1)
    or begin
        printf '%s\n' $out
        return 1
    end

    set -l bold (set_color --bold)
    set -l dim (set_color brblack)
    set -l cyan (set_color cyan)
    set -l normal (set_color normal)

    echo
    echo "  $bold$cyan Claude usage$normal"
    echo

    for line in $out
        # Usage limit lines: "Current session: 46% used · 2h 26m of 5h · resets Dec 12, 2:30pm (Europe/London)"
        # Everything after "used" is optional: right after a reset it is just "Current session: 0% used"
        if set -l m (string match -r '^Current (.+?): (\d+)% used(.*)$' -- $line)
            set -l label $m[2]
            set label (string replace -r '^week \((.+)\)$' 'Week · $1' -- $label)
            set label (string replace -r '^session$' 'Session' -- $label)
            # Drop the leading separator and the trailing timezone
            set -l note (string replace -r '^ · ' '' -- "$m[4]" | string replace -r ' \([^)]*\)$' '')
            # The 5-hour window only starts with the next message, so there is no reset time yet
            if test -z "$note" -a "$label" = Session
                set note 'no active window · 5h starts with your next message'
            end
            __usage_row $label $m[3] "$note"
            continue
        end

        # Section header; everything from here on is only shown with --verbose
        if string match -q "What's contributing*" -- $line
            test $verbose = 1; or break
            echo
            echo "  $bold$line$normal"
            continue
        end

        # Period lines: "Last 24h · 416 requests · 13 sessions"
        if set -l m (string match -r '^(Last \S+) · (.+)$' -- $line)
            echo
            echo "  $cyan$bold$m[2]$normal  $dim$m[3]$normal"
            continue
        end

        # Tip lines: "  75%  Start fresh when you switch tasks · run /clear"
        if set -l m (string match -r '^\s+(\d+%)\s+(.+?)(?: · (.+))?$' -- $line)
            set -l hint ''
            test -n "$m[4]"; and set hint "  $dim→ $m[4]$normal"
            printf '    %s%5s%s  %s%s\n' (set_color yellow) $m[2] $normal $m[3] "$hint"
            continue
        end

        # Top skills
        if set -l m (string match -r '^\s+Top skills: (.+)$' -- $line)
            echo "    $dim""Top skills:$normal $m[2]"
            continue
        end

        # Skip the subscription banner and blank lines; dim anything else
        string match -q 'You are currently using*' -- $line; and continue
        test -z "$line"; and continue
        echo "  $dim$line$normal"
    end
    echo
end

# ── Azure Speech ──────────────────────────────────────────────────────────────
# Free F0 tier: 500,000 neural-voice characters a month. Over that, Azure refuses
# new audio until the 1st (no charge on F0). The resource id is looked up once and
# cached outside the dotfiles repo, so no subscription id lives here.
function __usage_azure
    set -l quota 500000
    set -l cache ~/.cache/usage
    set -l data $cache/azure-month.tsv
    mkdir -p $cache

    if not command -q az
        echo "  Azure CLI not installed (sudo pacman -S azure-cli)" >&2
        return 1
    end

    set -l refresh 0
    set -l raw 0
    set -l verbose 0
    for a in $argv
        switch $a
            case -v --verbose
                set verbose 1
            case --refresh
                set refresh 1
            case --raw
                set raw 1
                set refresh 1
            case '*'
                echo "usage azure: unknown option $a" >&2
                return 1
        end
    end

    set -l month (date -u +%Y-%m)
    # Reuse the last result for 15 minutes (Azure's metrics lag a few minutes anyway)
    set -l age 99999
    if test -f $data
        set age (math (date +%s) - (stat -c %Y $data))
        # A cached result from last month is stale
        test (head -n1 $data) = "month	$month"; or set age 99999
    end

    if test $refresh = 1 -o $age -gt 900
        if not test -s $cache/azure-speech-id
            az cognitiveservices account list \
                --query "[?kind=='SpeechServices'] | [0].id" -o tsv >$cache/azure-speech-id 2>/dev/null
        end
        set -l id (cat $cache/azure-speech-id 2>/dev/null)
        if test -z "$id"
            rm -f $cache/azure-speech-id
            echo "  No Azure Speech resource found. Signed in? Try: az login" >&2
            return 1
        end
        set -l rows (az monitor metrics list --resource $id --metric SynthesizedCharacters \
            --interval P1D --aggregation Total --start-time (date -u +%Y-%m-01T00:00:00Z) --end-time (date -u +%Y-%m-%dT%H:%M:%SZ) \
            --query "value[0].timeseries[0].data[?total > `0`].[timeStamp, total]" -o tsv 2>&1)
        or begin
            # Stale id (resource recreated) or expired login
            rm -f $cache/azure-speech-id
            printf '  %s\n' $rows >&2
            echo "  Azure lookup failed. Signed in? Try: az login" >&2
            return 1
        end
        if test $raw = 1
            printf '%s\n' $rows
            return
        end
        printf 'month\t%s\n' $month >$data
        printf '%s\n' $rows >>$data
        set age 0
    end

    # Sum the month and find today
    set -l total 0
    set -l today 0
    set -l days
    set -l today_date (date -u +%Y-%m-%d)
    for row in (tail -n +2 $data)
        set -l f (string split \t -- $row)
        test (count $f) -ge 2; or continue
        set -l n (math "round($f[2])")
        set total (math $total + $n)
        set -l d (string sub -l 10 -- $f[1])
        test $d = $today_date; and set today $n
        set -a days "$d $n"
    end

    set -l bold (set_color --bold)
    set -l dim (set_color brblack)
    set -l cyan (set_color cyan)
    set -l normal (set_color normal)

    set -l pct (math -s1 "$total * 100 / $quota")
    set -l next (date -d (date +%Y-%m-01)" +1 month" '+%b %-d')
    set -l when "just now"
    test $age -ge 60; and set when (math "floor($age / 60)")" min ago"

    echo
    echo "  $bold$cyan Azure Speech usage$normal  $dim(F0 free tier · updated $when)$normal"
    echo
    __usage_row "This month" $pct "resets $next"
    printf '  %-20s %s%s%s of %s characters  %s· %s left, about %s clips at 6 characters%s\n' \
        '' $bold (__usage_thousands $total) $normal (__usage_thousands $quota) \
        $dim (__usage_thousands (math $quota - $total)) (__usage_thousands (math "floor(($quota - $total) / 6)")) $normal
    printf '  %-20s %s%s%s characters\n' Today $bold (__usage_thousands $today) $normal

    # Days with audio this month, most recent first (--verbose only)
    if test $verbose = 1; and set -q days[1]
        echo
        echo "  $dim""Days with audio this month:$normal"
        for d in (printf '%s\n' $days | sort -r | head -n 7)
            set -l p (string split ' ' -- $d)
            printf '    %s%s%s  %8s\n' $dim (date -d $p[1] '+%a %b %e') $normal (__usage_thousands $p[2])
        end
    end
    echo
end

# ── Shared ────────────────────────────────────────────────────────────────────
# One bar row: label, percent, note on the right
function __usage_row
    set -l label $argv[1]
    set -l pct (math "min(100, $argv[2])")
    set -l note $argv[3]
    set -l width 24
    set -l dim (set_color brblack)
    set -l normal (set_color normal)

    set -l filled (math "round($pct * $width / 100)")
    set -l empty (math "$width - $filled")

    # Gradient bar: each cell is coloured by its position along the
    # bar, green at 0% → yellow at 50% → red at 100%
    set -l bar ''
    for i in (seq 1 $filled)
        set bar "$bar"(set_color (__usage_gradient (math "($i - 0.5) / $width")))'█'
    end
    set bar "$bar$dim$(string repeat -n $empty '░')$normal"

    # Percentage takes the colour of the bar's leading edge
    set -l colour (__usage_gradient (math "$pct / 100"))

    printf '  %-20s %s %s%4s%%%s  %s%s%s\n' \
        $label "$bar" \
        (set_color --bold $colour) $argv[2] $normal \
        $dim $note $normal
end

# 85260 → 85,260
function __usage_thousands
    printf '%s' $argv[1] | rev | string replace -ra '(\d{3})(?=\d)' '$1,' | rev
end

# Map 0..1 to a hex colour: green (#4ade80) → yellow (#facc15) → red (#ef4444)
function __usage_gradient
    set -l t (math "min(1, max(0, $argv[1]))")
    set -l r; set -l g; set -l b
    if test $t -lt 0.5
        set -l u (math "$t * 2")
        set r (math "round(74 + (250 - 74) * $u)")
        set g (math "round(222 + (204 - 222) * $u)")
        set b (math "round(128 + (21 - 128) * $u)")
    else
        set -l u (math "($t - 0.5) * 2")
        set r (math "round(250 + (239 - 250) * $u)")
        set g (math "round(204 + (68 - 204) * $u)")
        set b (math "round(21 + (68 - 21) * $u)")
    end
    printf '%02x%02x%02x\n' $r $g $b
end
