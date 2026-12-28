# Role model

Four fake roles for the lab. Each role maps to exactly one Entra security group. Group membership is the sole source of truth for role based access. The Phase 3 lifecycle scripts add and remove users from these groups.

## Roles and mapping

| Role          | Entra security group           | Azure RBAC scope       | Azure RBAC role | Entra directory role (intent, not applied in Phase 2) |
|---------------|--------------------------------|------------------------|-----------------|--------------------------------------------------------|
| Help Desk     | `sg-azid-lab-dev-helpdesk`     | `rg-azid-lab-dev`      | Reader          | Helpdesk Administrator                                 |
| Clinical Ops  | `sg-azid-lab-dev-clinicalops`  | none                   | none            | none                                                   |
| HR            | `sg-azid-lab-dev-hr`           | none                   | none            | none                                                   |
| IT Admin      | `sg-azid-lab-dev-itadmin`      | `rg-azid-lab-dev`      | Contributor     | none                                                   |

## Role descriptions

**Help Desk.** First line support. Resets passwords, unlocks accounts, and triages tickets. Granted Reader on `rg-azid-lab-dev` so staff can inspect Azure resources during triage: look up what exists, read tags, and read configuration without being able to change anything. The Helpdesk Administrator Entra directory role is the intended binding for this group but is not applied in Phase 2 (see license note below).

**Clinical Ops.** Routine clinical operations staff. They are end users of the app, not operators of its infrastructure, so they do not need to read the Azure resources that host it. No Azure RBAC and no Entra directory role.

### Why Reader moved from Clinical Ops to Help Desk

The earlier draft granted Reader on the resource group to Clinical Ops. That was wrong: Clinical Ops are users of the service, not responders to its incidents, so giving them visibility into the Azure tier violates least privilege and would not change their day. Help Desk is the role that actually triages things that look broken in Azure (resource missing, wrong tag, stopped VM), and Reader is the least privilege that supports that work. Moved for Phase 2 to keep the role model honest about who needs what.

**HR.** People operations. Initiates onboarding and offboarding requests that feed the Phase 3 scripts. The HR role itself holds no Azure RBAC and no Entra directory role in this lab, because HR acts through the lifecycle automation, not by directly touching the tenant.

**IT Admin.** Infrastructure administrators. Contributor on `rg-azid-lab-dev`: full management of everything inside the resource group, but no role assignment or subscription level power. No tenant wide Entra directory role in the lab.

## License note

This lab runs on Entra ID free tier. Assigning Entra directory roles to groups requires Entra ID P1 (role assignable groups). The Entra directory role column above records intent for future production use. Phase 3 scripts assign directory roles to individual users where needed, which is free tier compatible.

## What exists in the tenant after Phase 2 apply

- `rg-azid-lab-dev` resource group
- Four security groups listed above
- Two RBAC assignments: Clinical Ops group → Reader on the RG, IT Admin group → Contributor on the RG

Nothing else. No users are added to groups until Phase 3.
