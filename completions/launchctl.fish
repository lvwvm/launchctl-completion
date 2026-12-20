# launchctl completion for fish (launchctl-completions).
# Mirrors zsh/_launchctl. Missing discovery tools yield no candidates.

complete -c launchctl -e

function __launchctl_completions_list_pids
    command ps axo pid= 2>/dev/null | string trim | sort -n
end

function __launchctl_completions_list_uids
    command dscl . -list /Users UniqueID 2>/dev/null | awk '{print $2}' | sort -n
end

function __launchctl_completions_list_asids
    return 1
end

function __launchctl_completions_list_labels
    command launchctl list 2>/dev/null | awk 'NR > 1 && $3 !~ /^0x[0-9a-fA-F]+\.(anonymous|mach_init)/ {print $3}'
end

function __launchctl_completions_list_started
    command launchctl list 2>/dev/null | awk 'NR > 1 && $1 != "-" && $3 !~ /^0x[0-9a-fA-F]+\.(anonymous|mach_init)/ {print $3}'
end

function __launchctl_completions_list_stopped
    command launchctl list 2>/dev/null | awk 'NR > 1 && $1 == "-" && $3 !~ /^0x[0-9a-fA-F]+\.(anonymous|mach_init)/ {print $3}'
end

function __launchctl_completions_list_envvars
    command printenv 2>/dev/null | string match -rg '^([^=]+)=' | sort -u
end

function __launchctl_completions_list_umasks
    set -l digits 0 1 2 3 4 5 6 7
    for a in $digits
        for b in $digits
            printf '%s\n' $a$b$digits
        end
    end
end

function __launchctl_completions_list_segments_and_sections
    command -q fd; and command -q segment_dumper; or return 1
    set -l files (command fd . --type x (string split : -- $PATH) 2>/dev/null)
    test (count $files) -gt 0; or return 1
    command segment_dumper $files 2>/dev/null | sort -u
end

function __launchctl_completions_list_signals
    seq 1 31
    command kill -l 2>/dev/null | string split -n ' '
end

function __launchctl_completions_domain_ids -a root
    switch $root
        case user gui
            __launchctl_completions_list_uids
        case login
            __launchctl_completions_list_asids
        case pid
            __launchctl_completions_list_pids
    end
end

function __launchctl_completions_service_targets -a domain_target state
    set -l labels
    switch $state
        case started
            set labels (__launchctl_completions_list_started)
        case stopped
            set labels (__launchctl_completions_list_stopped)
        case '*'
            set labels (__launchctl_completions_list_labels)
    end
    for label in $labels
        test -n "$label"; and printf '%s/%s\n' $domain_target $label
    end
end

# targets MODE STATE CUR: MODE is domain, service, or any.
function __launchctl_completions_targets -a mode state cur
    if not string match -q -- '*/*' "$cur"
        switch $mode
            case domain
                echo system
            case service
                echo system/
            case any
                echo system
                echo system/
        end
        printf '%s/\n' user login gui pid
        return
    end

    set -l root (string split -m1 / -- $cur)[1]
    if string match -q -- '*/*/*' "$cur"
        test $mode = domain; and return 1
        __launchctl_completions_service_targets (string replace -r '/[^/]*$' '' -- $cur) $state
        return
    end

    if test $root = system
        test $mode = domain; and return 1
        __launchctl_completions_service_targets system $state
        return
    end

    for id in (__launchctl_completions_domain_ids $root)
        test -n "$id"; or continue
        switch $mode
            case domain
                echo $root/$id
            case service
                echo $root/$id/
            case any
                echo $root/$id
                echo $root/$id/
        end
    end
end

# flags TOKENS -- FLAG...: print FLAGs not already among TOKENS[3..].
function __launchctl_completions_flags
    set -l split (contains -i -- -- $argv)
    # A negative end index keeps the slice empty for short lines; an explicit
    # end below the start would make fish return the range reversed.
    set -l used $argv[1..(math $split - 1)]
    set used $used[3..-1]
    for flag in $argv[(math $split + 1)..-1]
        contains -- $flag $used; or printf "%s\n" $flag
    end
end

function __launchctl_completions_service_paths
    set -l paths ~/Library/Launch*/* /Library/Launch*/*
    printf '%s\n' $paths
    __fish_complete_suffix .plist
end

# nested TOKENS START CUR: complete TOKENS[START..] CUR as a command line.
function __launchctl_completions_nested -a start
    set -l tokens $argv[2..-2]
    set -l cur $argv[-1]
    set -l words
    test $start -le (count $tokens); and set words (string escape -- $tokens[$start..-1])
    complete -C (string join ' ' -- $words "$cur")
end

function __launchctl_completions_commands
    printf '%s\t%s\n' \
        asuser 'execute a command as another user' \
        attach 'attach to a service' \
        blame 'print the reason a service is running' \
        bootout 'remove a service or domain' \
        bootstrap 'load a service or domain' \
        bsexec 'execute a command in a bootstrap context' \
        config 'configure launchd' \
        debug 'debug a service' \
        disable 'disable a service' \
        enable 'enable a service' \
        error 'describe an error code' \
        examine 'examine a process' \
        getenv 'print an environment variable' \
        help 'show help for a subcommand' \
        hostinfo 'print host information' \
        kickstart 'restart a service' \
        kill 'send a signal to a service' \
        limit 'print or set resource limits' \
        list 'list services' \
        load 'load a service definition' \
        managername 'print the manager name' \
        managerpid 'print the manager process ID' \
        manageruid 'print the manager user ID' \
        plist 'inspect a Mach-O segment and section' \
        print 'print a domain or service' \
        print-cache 'print the service cache' \
        print-disabled 'print disabled services in a domain' \
        procinfo 'print process information' \
        reboot 'reboot the system or a user session' \
        remove 'remove a service' \
        resolveport 'resolve a Mach port' \
        setenv 'set an environment variable' \
        start 'start a service' \
        stop 'stop a service' \
        submit 'submit a command as a service' \
        unload 'unload a service definition' \
        unsetenv 'unset an environment variable' \
        variant 'print the launchd variant' \
        version 'print the launchd version' \
        bootshell 'enter or continue the boot shell' \
        print-token 'print an XPC token' \
        dump-xsc 'dump an XPC service category' \
        dumpjpcategory 'dump a jetsam priority category' \
        dumpstate 'dump launchd state'
end

function __launchctl_completions_tokens
    # fish >= 4 deprecates -o in favour of -x.
    commandline -xpc 2>/dev/null; or commandline -opc
end

function __launchctl_completions_complete
    set -l tokens (__launchctl_completions_tokens)
    set -l cur (commandline -ct)
    set -l n (count $tokens)

    if test $n -le 1
        __launchctl_completions_commands
        return
    end

    set -l subcommand $tokens[2]
    set -l prev $tokens[-1]

    switch $subcommand
        case asuser bsexec
            if test $n -eq 2
                if test $subcommand = asuser
                    __launchctl_completions_list_uids
                else
                    __launchctl_completions_list_pids
                end
            else
                __launchctl_completions_nested 4 $tokens "$cur"
            end

        case attach
            if string match -q -- '-*' "$cur"
                __launchctl_completions_flags $tokens -- -k -s -x
            else
                __launchctl_completions_targets service started "$cur"
            end

        case blame disable
            __launchctl_completions_targets service started "$cur"

        case bootout bootstrap
            set -l state started
            test $subcommand = bootstrap; and set state stopped
            if test $n -eq 2
                __launchctl_completions_targets any $state "$cur"
            else
                __launchctl_completions_targets service $state "$cur"
                __launchctl_completions_service_paths
            end

        case config
            switch $n
                case 2
                    printf '%s\n' system user
                case 3
                    printf '%s\n' umask path
                case '*'
                    switch $tokens[4]
                        case umask
                            __launchctl_completions_list_umasks
                        case path
                            __fish_complete_path "$cur"
                    end
            end

        case debug submit
            set -l dashdash (contains -i -- -- $tokens[3..-1])
            if test -n "$dashdash"
                __launchctl_completions_nested (math $dashdash + 3) $tokens "$cur"
                return
            end
            if test $subcommand = debug
                switch $prev
                    case --program --stdin --stdout --stderr
                        __fish_complete_path "$cur"
                        return
                    case --environment
                        __launchctl_completions_list_envvars | string replace -r '$' =
                        return
                end
                if test $n -eq 2
                    __launchctl_completions_targets service all "$cur"
                else
                    __launchctl_completions_flags $tokens -- --program --guard-malloc \
                        --malloc-stack-logging --malloc-nano-allocator --start-suspended \
                        --debug-libraries --introspection-libraries --NSZombie --32 \
                        --stdin --stdout --stderr --environment --
                end
            else
                switch $prev
                    case -p -o -e
                        __fish_complete_path "$cur"
                        return
                    case -l
                        return
                end
                set -l flags -l -p -o -e
                contains -- -l $tokens[3..-1]; and set -a flags --
                __launchctl_completions_flags $tokens -- $flags
            end

        case enable
            __launchctl_completions_targets service stopped "$cur"

        case error
            if test $n -eq 2
                printf '%s\n' posix mach bootstrap
            else
                switch $tokens[3]
                    case bootstrap
                        seq 0 56; seq 1000 1003; seq 1100 1105; seq 1601 1607
                    case mach
                        seq 1 56
                    case posix
                        seq 0 164
                end
            end

        case examine
            echo @PID
            __launchctl_completions_nested 3 $tokens "$cur"

        case getenv unsetenv
            __launchctl_completions_list_envvars

        case help
            __launchctl_completions_commands

        case kickstart
            if string match -q -- '-*' "$cur"
                __launchctl_completions_flags $tokens -- -k -p
            else
                __launchctl_completions_targets service started "$cur"
            end

        case kill
            if test $n -eq 2
                __launchctl_completions_list_signals
            else
                __launchctl_completions_targets service stopped "$cur"
            end

        case limit
            if test $n -eq 2
                printf '%s\n' cpu filesize data stack core rss memlock maxproc maxfiles
            else
                echo unlimited
            end

        case list remove start stop
            __launchctl_completions_list_labels

        case load unload
            switch $prev
                case -S
                    printf '%s\n' Aqua Background LoginWindow StandardIO System
                    return
                case -D
                    printf '%s\n' system local network user
                    return
            end
            if string match -q -- '-*' "$cur"
                __launchctl_completions_flags $tokens -- -w -F -S -D
            else
                __launchctl_completions_service_paths
            end

        case plist
            if test $n -eq 2
                __launchctl_completions_list_segments_and_sections
            else
                __fish_complete_path "$cur"
            end

        case print
            __launchctl_completions_targets any all "$cur"

        case print-disabled
            __launchctl_completions_targets domain all "$cur"

        case procinfo
            __launchctl_completions_list_pids

        case reboot
            printf '%s\n' system halt userspace logout apps -s

        case resolveport
            test $n -eq 2; and __launchctl_completions_list_pids

        case bootshell
            echo continue
    end
    return 0
end

complete -c launchctl -f -a '(__launchctl_completions_complete)'
