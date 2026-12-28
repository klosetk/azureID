# automation

PowerShell scripts for lab user lifecycle. Driven by GitHub Actions in `.github/workflows/`. No long lived secrets; CI auths through OIDC federated credentials on an Entra app.

## Layout

- `modules/AzIdLab/AzIdLab.psm1` shared helpers: lab name guard, log redaction, Graph connection, group lookup, password generator.
- `Invoke-Onboarding.ps1` creates the user if absent and adds them to the role group. Idempotent, dry run default.
- `Invoke-Offboarding.ps1` disables the user and removes them from all four role groups. Idempotent, dry run default.
- `logs/` created at run time. Gitignored.
- `requests/` reserved for future committed request files. Not used yet because Phase 3 uses `workflow_dispatch` inputs only.

## Running locally

Scripts default to `-DryRun:$true`. To actually write, pass `-DryRun:$false`.

```
Install-Module Microsoft.Graph -Scope CurrentUser -Force
./Invoke-Onboarding.ps1 -DisplayName 'Taylor Lab' -MailNickname 'taylor.lab' -Role helpdesk
./Invoke-Onboarding.ps1 -DisplayName 'Taylor Lab' -MailNickname 'taylor.lab' -Role helpdesk -DryRun:$false
./Invoke-Offboarding.ps1 -UserPrincipalName 'taylor.lab@<tenant>.onmicrosoft.com' -DryRun:$false
```

Local runs sign you in to Graph interactively through your browser. CI runs use the federated service principal.

## Log format

One JSON object per line on stdout. Every string value is passed through `Hide-Identifier`, which replaces UUIDs with `<id>` and the tenant's `.onmicrosoft.com` domain with `<tenant>`. Example:

```
{"timestamp":"2027-01-01T00:00:00Z","action":"createUser","outcome":"created","upn":"taylor.lab@<tenant>","id":"<id>"}
```

## Lab guard

Both scripts refuse any `DisplayName`, `MailNickname`, or UPN local part that does not contain the substring `lab` (case insensitive). This protects against being run against real users in another tenant.
