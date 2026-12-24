$ErrorActionPreference = 'Stop'
$rows = Import-Csv (Join-Path $PSScriptRoot 'practice-data.csv')
$results = [System.Collections.Generic.List[object]]::new()

function Evaluate($row) {
    $v = @{}
    foreach ($key in @('reset', 'enable', 'input_a', 'input_b')) {
        if ($row -is [System.Collections.IDictionary]) { $v[$key] = $row[$key] }
        else { $v[$key] = $row.$key }
        if ([string]::IsNullOrEmpty($v[$key])) { return 'INVALID: missing input' }
        if ($v[$key] -notin @('0', '1')) { return "INVALID: $key must be 0 or 1" }
    }
    if ($v.reset -eq '0' -and $v.enable -eq '1' -and $v.input_a -eq '1' -and $v.input_b -eq '1') { return '1' }
    return '0'
}

if ($rows.Count -ne 16) { throw "Expected 16 input rows, found $($rows.Count)" }
foreach ($row in $rows) {
    $observed = Evaluate $row
    $results.Add([pscustomobject]@{test_id=$row.case_id;test_case='Provided truth-table row';expected=$row.expected_output;observed=$observed;pass_fail=$(if ($observed -eq $row.expected_output) {'PASS'} else {'FAIL'});evidence="$($row.case_id): evaluate(reset,enable,input_a,input_b)=$observed"})
}

$extra = @(
    @{id='V01';name='Normal enabled conjunction';row=@{reset='0';enable='1';input_a='1';input_b='1'};expected='1'},
    @{id='V02';name='Missing input_a';row=@{reset='0';enable='1';input_a='';input_b='1'};expected='INVALID: missing input'},
    @{id='V03';name='Constraint violation: input_a=2';row=@{reset='0';enable='1';input_a='2';input_b='1'};expected='INVALID: input_a must be 0 or 1'}
)
foreach ($test in $extra) {
    $observed = Evaluate $test.row
    $results.Add([pscustomobject]@{test_id=$test.id;test_case=$test.name;expected=$test.expected;observed=$observed;pass_fail=$(if ($observed -eq $test.expected) {'PASS'} else {'FAIL'});evidence="evaluate($($test.row | ConvertTo-Json -Compress)) -> $observed"})
}
$results | Export-Csv (Join-Path $PSScriptRoot 'validation-results.csv') -NoTypeInformation
if (($results | Where-Object pass_fail -ne 'PASS').Count -gt 0) { throw 'One or more checks failed.' }
Write-Output "PASS: $($results.Count) checks (16 table rows + 3 edge cases). Wrote validation-results.csv."
