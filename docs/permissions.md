# Microsoft Graph permissions

Phase 3 lifecycle automation runs app-only against Microsoft Graph using an Entra service principal reached by OIDC federated credentials from GitHub Actions. All permissions are Application permissions (type `Role`), not delegated. Admin consent is granted at apply time by Terraform.

## Permissions requested

| Permission                   | Type        | Why it is needed                                                         |
|------------------------------|-------------|---------------------------------------------------------------------------|
| `User.ReadWrite.All`         | Application | Create and disable fake lab users.                                        |
| `GroupMember.ReadWrite.All`  | Application | Add and remove lab users to or from the four role security groups.        |
| `Group.Read.All`             | Application | Look up a role group by display name before changing its membership.      |

## Deliberately not requested

- `Directory.ReadWrite.All`: far broader than needed, grants write to any directory object.
- `RoleManagement.ReadWrite.Directory`: not needed. Phase 3 does not assign any Entra directory role (needs P1 to target a group; targeting a user is out of scope for this phase).
- Any Azure RBAC role: the automation calls Graph only, and never touches the Azure resource plane.

## How consent is applied

Terraform declares the required permissions on the `azuread_application` through `required_resource_access` blocks (for visibility in the portal), and admin consents them to the service principal through `azuread_app_role_assignment` resources. The identity running `terraform apply` must be a Global Administrator in the tenant, which is the default for the owner of an Azure free account tenant.

## How to revoke

- Reducing a permission: edit `infra/github_oidc.tf` to remove the `azuread_app_role_assignment` and matching `resource_access` entry, then `terraform apply`. The grant disappears on the next run.
- Revoking all Phase 3 access: `terraform destroy` (or `terraform destroy -target=...` for the relevant resources). The service principal and its grants go away together.
