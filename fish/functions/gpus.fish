function gpus --description 'Tiled ssh+nvitop view of GPU hosts in window 0 of the current tmux session'
    # Usage: gpus [host ...]   (default: mlrg1 mlrg2 morph phoenix)
    # Replaces whatever is in window 0 (creating it if absent). Panes are labelled
    # with the host name; a pane that fails (ssh/nvitop error) stays open for inspection.
    if not set -q TMUX
        echo "gpus: not inside tmux" >&2
        return 1
    end
    set -l hosts $argv
    test (count $hosts) -eq 0; and set hosts mlrg1 mlrg2 morph phoenix

    set -l sess (tmux display -p '#{session_name}')
    set -l win "=$sess:0"
    # bash -lc: uvx is only on the login PATH on the mlrg nodes
    set -l cmd "ssh -t %s \"bash -lc 'uvx nvitop'\""

    set -l first (printf $cmd $hosts[1])
    # Build one chained tmux invocation so it completes even if run from window 0.
    set -l args
    if tmux list-windows -t "=$sess" -F '#{window_index}' | string match -q 0
        set args respawn-window -k -t $win $first
    else
        set args new-window -d -t $win $first
    end
    set -a args \; set -w -t $win remain-on-exit failed \; set -p -t $win.0 @host $hosts[1]
    # Panes are addressed by index (assumes pane-base-index 0); each split goes after the previous pane.
    for i in (seq 2 (count $hosts))
        set -l prev (math $i - 2)
        set -l cur (math $i - 1)
        set -a args \; split-window -d -t $win.$prev (printf $cmd $hosts[$i]) \; select-layout -t $win tiled
        set -a args \; set -p -t $win.$cur @host $hosts[$i]
    end
    set -a args \; select-layout -t $win tiled \
        \; set -w -t $win pane-border-status top \
        \; set -w -t $win pane-border-format ' #{?pane_active,#[reverse],}#{@host}#[default] ' \
        \; set -w -t $win automatic-rename off \
        \; rename-window -t $win gpus
    tmux $args
end
