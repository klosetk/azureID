#Requires -Version 7.0
<#
.SYNOPSIS
Offboard a fake lab user: disable them and remove them from all role groups.

.DESCRIPTION
Idempotent. Running twice with the same UPN is a no op. Default DryRun is true,
pass -DryRun:$false to actually write. The UPN's local part must contain "lab".
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$UserPrincipalName,
    [bool]$DryRun = $true
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

Import-Module (Join-Path $PSScriptRoot 'modules/AzIdLab') -Force

$localPart = ($UserPrincipalName -split '@')[0]
Assert-LabName -Value $localPart -Field 'UserPrincipalName local part'

Write-StructuredLog -Action 'start' -Outcome 'info' -Data @{
    dryRun = $DryRun
    upn    = $UserPrincipalName
}

Connect-AzIdLabGraph

$user = Get-MgUser -Filter "userPrincipalName eq '$UserPrincipalName'" -ErrorAction SilentlyContinue
if (-not $user) {
    Write-StructuredLog -Action 'findUser' -Outcome 'not-found' -Data @{ upn = $UserPrincipalName }
    throw "User not found: $(Hide-Identifier $UserPrincipalName)"
}

if ($user.AccountEnabled) {
    if ($DryRun) {
        Write-StructuredLog -Action 'disableUser' -Outcome 'dry-run' -Data @{ upn = $UserPrincipalName }
    } else {
        Update-MgUser -UserId $user.Id -AccountEnabled:$false
        Write-StructuredLog -Action 'disableUser' -Outcome 'disabled' -Data @{ upn = $UserPrincipalName }
    }
} else {
    Write-StructuredLog -Action 'disableUser' -Outcome 'skipped' -Data @{
        upn    = $UserPrincipalName
        reason = 'already disabled'
    }
}

foreach ($slug in 'helpdesk','clinicalops','hr','itadmin') {
    $g = Get-RoleGroup -RoleSlug $slug
    $members = Get-MgGroupMember -GroupId $g.Id -All
    $isMember = @($members | Where-Object { $_.Id -eq $user.Id }).Count -gt 0
    if (-not $isMember) {
        Write-StructuredLog -Action 'removeFromGroup' -Outcome 'skipped' -Data @{
            group  = $g.DisplayName
            reason = 'not a member'
        }
        continue
    }
    if ($DryRun) {
        Write-StructuredLog -Action 'removeFromGroup' -Outcome 'dry-run' -Data @{ group = $g.DisplayName }
    } else {
        Remove-MgGroupMemberByRef -GroupId $g.Id -DirectoryObjectId $user.Id
        Write-StructuredLog -Action 'removeFromGroup' -Outcome 'removed' -Data @{ group = $g.DisplayName }
    }
}

Write-StructuredLog -Action 'end' -Outcome 'success' -Data @{ dryRun = $DryRun }
