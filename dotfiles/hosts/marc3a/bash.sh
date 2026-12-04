# Interactive host settings. Load scientific modules explicitly when needed.

# The group's software (see /home/domaros/marc3a/docs/software.md).
if type module >/dev/null 2>&1; then
    module use /home/domaros/marc3a/modules
fi
