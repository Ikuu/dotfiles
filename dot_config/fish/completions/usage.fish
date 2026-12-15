complete -c usage -f
complete -c usage -n __fish_use_subcommand -a claude -d 'Claude Code plan usage'
complete -c usage -n __fish_use_subcommand -a azure -d 'Azure Speech characters this month'
complete -c usage -n '__fish_seen_subcommand_from claude' -l raw -d 'Original /usage output'
complete -c usage -s v -l verbose -d 'Show Claude details, local Codex tokens and Azure daily usage'
complete -c usage -n '__fish_seen_subcommand_from azure' -l refresh -d 'Skip the 15-minute cache'
complete -c usage -n '__fish_seen_subcommand_from azure' -l raw -d 'Raw daily rows from Azure'
complete -c usage -n __fish_use_subcommand -a 'codex openai' -d 'Codex plan usage (OpenAI)'
complete -c usage -n '__fish_seen_subcommand_from codex openai' -l raw -d 'Latest local quota JSON'
