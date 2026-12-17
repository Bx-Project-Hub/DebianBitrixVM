# Default Ansible callback output. Keep complete details in private logs.
function record(file, line) {
    print line >> file
    fflush(file)
}
function show(line) {
    print line
    fflush()
}
{
    record(full, $0)
    line = $0
    sub(/\r$/, "", line)

    if (line ~ /^(PLAY |TASK \[|RUNNING HANDLER \[)/) {
        task = line
        sub(/[[:space:]]+\*+$/, "", task)
        debug_output = 0
        recap = (line ~ /^PLAY RECAP/)
        show(task)
        next
    }
    if (recap && line ~ /[[:space:]]ok=[0-9]+/) {
        record(ok, line)
        if (line ~ /[[:space:]](failed|unreachable|skipped|ignored|rescued)=[1-9][0-9]*/) {
            record(attention, line)
        }
        show(line)
        next
    }
    if (line ~ /^(skipping:|included:)/ || line ~ /=> skipping:/) {
        if (line ~ /^skipping:|=> skipping:/) record(attention, task " | " line)
        next
    }
    if (line ~ /^(fatal:|failed:|unreachable:|ERROR|\[ERROR\]|\[WARNING\]|\[DEPRECATION WARNING\]|WARNING|Warning:)/) {
        record(attention, task " | " line)
        # Module arguments can contain passwords. Keep failure payloads in the log.
        sub(/[[:space:]]*\(item=.*/, "", line)
        sub(/[[:space:]]*=>.*/, "", line)
        show(line)
        debug_output = 0
        next
    }
    if (line ~ /^\.\.\.ignoring/) {
        record(attention, task " | " line)
        show(line)
        next
    }
    if (line ~ /^(ok|changed):/) {
        record(ok, task " | " line)
        # Explicit debug results (without loop item payloads) are required by the menu.
        debug_output = (line ~ /^ok: \[[^]]+\] => \{$/)
        if (debug_output) show(line)
        next
    }
    if (debug_output) {
        record(ok, line)
        show(line)
        if (line ~ /^}/) debug_output = 0
    }
}
