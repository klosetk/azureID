Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$script:LabRoles = @('helpdesk','clinicalops','hr','itadmin')

function Assert-LabName {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Value,
        [Parameter(Mandatory)][string]$Field
    )
    if ($Value -notmatch '(?i)lab') {
        throw "Lab guard: $Field must contain the substring 'lab' (case insensitive). Got: $(Hide-Identifier $Value)"
    }
}

function Assert-ValidRole {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$Role)
    if ($Role -notin $script:LabRoles) {
        throw "Invalid role '$Role'. Must be one of: $($script:LabRoles -join ', ')."
    }
}

function Hide-Identifier {
    [CmdletBinding()]
    param([Parameter(Mandatory,ValueFromPipeline)][AllowEmptyString()][string]$Value)
    process {
        if ([string]::IsNullOrEmpty($Value)) { return $Value }
        $v = $Value -replace '[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}', '<id>'
        $v = $v -replace '(?i)@[a-z0-9\-]+\.onmicrosoft\.com', '@<tenant>'
        return $v
    }
}

function Write-StructuredLog {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Action,
        [Parameter(Mandatory)][string]$Outcome,
        [hashtable]$Data = @{}
    )
    $event = [ordered]@{
        timestamp = (Get-Date).ToUniversalTime().ToString('o')
        action    = $Action
        outcome   = $Outcome
    }
    foreach ($k in $Data.Keys) {
        $raw = $Data[$k]
        if ($raw -is [string]) { $raw = Hide-Identifier $raw }
        $event[$k] = $raw
    }
    $event | ConvertTo-Json -Compress -Depth 5
}

function Connect-AzIdLabGraph {
    [CmdletBinding()]
    param()

    if ($env:GITHUB_ACTIONS -eq 'true') {
        # In CI: azure/login@v2 (OIDC) has logged az CLI in as the lifecycle SP.
        $token = az account get-access-token --resource-type ms-graph --query accessToken -o tsv 2>$null
        if (-not $token) { throw "Failed to acquire a Graph token. Is azure/login configured on this job?" }
        $secure = ConvertTo-SecureString $token -AsPlainText -Force
        Connect-MgGraph -AccessToken $secure -NoWelcome | Out-Null
    } else {
        # Local development: delegated scopes through browser.
        Connect-MgGraph -Scopes 'User.ReadWrite.All','GroupMember.ReadWrite.All','Group.Read.All' -NoWelcome | Out-Null
    }
}

function Get-DefaultTenantDomain {
    [CmdletBinding()]
    param()
    $org = Get-MgOrganization -ErrorAction Stop | Select-Object -First 1
    $def = $org.VerifiedDomains | Where-Object { $_.IsDefault } | Select-Object -First 1
    if (-not $def) { throw "No default verified domain found on the tenant." }
    return $def.Name
}

function Get-RoleGroup {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$RoleSlug)
    Assert-ValidRole -Role $RoleSlug
    $displayName = "sg-azid-lab-dev-$RoleSlug"
    $g = Get-MgGroup -Filter "displayName eq '$displayName'" -ErrorAction Stop
    if (-not $g) { throw "Role group not found: $displayName" }
    if ($g -is [array] -and $g.Count -gt 1) { throw "Multiple groups named '$displayName' (expected one)." }
    return $g | Select-Object -First 1
}

function New-LabPassword {
    [CmdletBinding()]
    param()
    # 24 chars, mixed character classes. Never logged.
    $bytes = [byte[]]::new(18)
    [System.Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes)
    $b64 = [Convert]::ToBase64String($bytes).Replace('/','x').Replace('+','y').Replace('=','z')
    return ($b64 + 'Aa1!')
}

Export-ModuleMember -Function Assert-LabName, Assert-ValidRole, Hide-Identifier, Write-StructuredLog, Connect-AzIdLabGraph, Get-DefaultTenantDomain, Get-RoleGroup, New-LabPassword
