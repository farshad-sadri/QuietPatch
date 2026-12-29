@{
    Severity     = @('Error', 'Warning')
    ExcludeRules = @(
        # QuietPatch is an interactive CLI utility that uses colored console output.
        'PSAvoidUsingWriteHost'
    )
}
