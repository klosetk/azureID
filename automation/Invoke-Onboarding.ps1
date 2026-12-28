#Requires -Version 7.0
<#
.SYNOPSIS
Onboard a fake lab user: create the user if absent, add them to their role group.

.DESCRIPTION
Idempotent. Running twice with the same inputs is a no op. Default DryRun is true,
pass -DryRun:$false to actually write. Every DisplayName and MailNickname must
contain the substring "lab".
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$DisplayName,
    [Parameter(Mandatory)][string]$MailNickname,
    [Parameter(Mandatory)][ValidateSet('helpdesk','clinicalops','hr','itadmin')][string]$Role,
    [bool]$DryRun = $true
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

Import-Module (Join-Path $PSScriptRoot 'modules/AzIdLab') -Force

Assert-LabName -Value $DisplayName  -Field 'DisplayName'
Assert-LabName -Value $MailNickname -Field 'MailNickname'
Assert-ValidRole -Role $Role

Write-StructuredLog -Action 'start' -Outcome 'info' -Data @{
    dryRun       = $DryRun
    role         = $Role
    displayName  = $DisplayName
    mailNickname = $MailNickname
}

Connect-AzIdLabGraph

$domain = Get-DefaultTenantDomain
$upn = "$MailNickname@$domain"

$existing = Get-MgUser -Filter "userPrincipalName eq '$upn'" -ErrorAction SilentlyContinue
if ($existing) {
    Write-StructuredLog -Action 'createUser' -Outcome 'skipped' -Data @{
        upn    = $upn
        id     = $existing.Id
        reason = 'already exists'
    }
    $userId = $existing.Id
} elseif ($DryRun) {
    Write-StructuredLog -Action 'createUser' -Outcome 'dry-run' -Data @{ upn = $upn }
    $userId = $null
} else {
    $passwordProfile = @{
        password                      = (New-LabPassword)
        forceChangePasswordNextSignIn = $true
    }
    $new = New-MgUser `
        -DisplayName        $DisplayName `
        -MailNickname       $MailNickname `
        -UserPrincipalName  $upn `
        -AccountEnabled:$true `
        -PasswordProfile    $passwordProfile
    $userId = $new.Id
    Write-StructuredLog -Action 'createUser' -Outcome 'created' -Data @{ upn = $upn; id = $userId }
}

$group = Get-RoleGroup -RoleSlug $Role

if ($null -eq $userId) {
    # Dry run with no existing user: no membership action possible.
    Write-StructuredLog -Action 'addToGroup' -Outcome 'dry-run' -Data @{
        group  = $group.DisplayName
        reason = 'user not created in dry run'
    }
} else {
    $members = Get-MgGroupMember -GroupId $group.Id -All
    $alreadyMember = @($members | Where-Object { $_.Id -eq $userId }).Count -gt 0
    if ($alreadyMember) {
        Write-StructuredLog -Action 'addToGroup' -Outcome 'skipped' -Data @{
            group  = $group.DisplayName
            reason = 'already member'
        }
    } elseif ($DryRun) {
        Write-StructuredLog -Action 'addToGroup' -Outcome 'dry-run' -Data @{ group = $group.DisplayName }
    } else {
        New-MgGroupMember -GroupId $group.Id -DirectoryObjectId $userId | Out-Null
        Write-StructuredLog -Action 'addToGroup' -Outcome 'added' -Data @{ group = $group.DisplayName }
    }
}

Write-StructuredLog -Action 'end' -Outcome 'success' -Data @{ dryRun = $DryRun }
