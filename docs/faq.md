# Frequently Asked Questions (FAQ)

This section provides answers to some of the most common questions regarding the AzPolicyLens Auto Documentation Pipelines and wikis.

## AzPolicyLens PowerShell Module

### Can I manually generate policy documentation without using the pipelines?

<details>

<summary>Click to expand the answer</summary>

You can manually generate policy documentation using the AzPolicyLens PowerShell module. The process is documented in the [How to Manually Generate Policy Wiki](how-to/manually-generate-policy-wiki.md) guide.

</details>

### How to get help for the AzPolicyLens PowerShell module cmdlets?

<details>

<summary>Click to expand the answer</summary>

All the cmdlets in the AzPolicyLens PowerShell modules are fully documented. The module help files are embedded within the modules.

To get a list of all cmdlets in the AzPolicyLens modules, you can run the following command:

```PowerShell
#AzPolicyLens.Discovery module
Get-Command -Module AzPolicyLens.Discovery

#AzPolicyLens.Wiki module
Get-Command -Module AzPolicyLens.Wiki
```

To get detailed help for a specific cmdlet, you can use the `Get-Help` cmdlet. For example, to get help for the `Invoke-AzplEnvironmentDiscovery` cmdlet, you can run:

```PowerShell
Get-Help Invoke-AzplEnvironmentDiscovery -Full
```

</details>

### Why are AzPolicyLens separated into two child modules?

<details>

<summary>Click to expand the answer</summary>

To support the scenario where the environment discovery and policy wiki generation are performed separately by separate teams or processes, the AzPolicyLens PowerShell module is divided into two child modules:

- `AzPolicyLens.Discovery`: This module contains cmdlets related to environment discovery
- `AzPolicyLens.Wiki`: This module contains cmdlets related to policy documentation wiki generation

To consume the environment discovery data created by the `AzPolicyLens.Discovery` module, the `AzPolicyLens.Wiki` module must use have the following information:
- Same encryption key file used to encrypt the environment discovery artifact.

</details>

## Security Considerations

### How is sensitive information handled in the pipelines?

<details>

<summary>Click to expand the answer</summary>

The AzPolicyLens Auto Documentation Pipelines are designed with security best practices in mind. The discovery artifact only contains information required for generating policy documentation and does not include any sensitive information such as passwords, secrets, or personal data.

The following information are collected in the environment discovery artifact:

- Full payload of Azure Policy Assignments, Definitions, Initiatives, and Exemptions
- Azure Management Group hierarchy
  - name, id
  - parent management group id and name
- Azure Subscriptions under the management groups
  - name, subscription id, tenant id
  - parent management group
  - management group ancestor chain
  - state and quota id (type of subscription)
- Azure Role Assignments created for the Policy Assignments
  - id
  - principal id and type
  - scope
  - role definition id
- Azure Role Definitions referenced by the Role Assignments
  - id, name, description, type
  - assignable scopes
  - is service role
- Built-in policy metadata associated with the policies and configured to be included in the discovery
- Policy Assignment Compliance
  - policy assignment name, id and assigned scope
  - subscription id
  - compliance state and percentage
  - count for resources in different compliance states
- Subscription Compliance Summary under the management group
  - subscription id
  - compliance stage and percentage
  - count for resources in different compliance states
- Compliance summary by policy definition group under the management group
  - policy definition group name
  - policy definition reference id
  - policy definition id
  - policy assignment id
  - subscription id
  - policy metadata Id for built-in policy metadata
  - count for resources in different compliance states

The content of the discovery artifact can be manually examined using the AzPolicyLens PowerShell module cmdlet `Import-AzplEnvironmentDiscovery`.

None of above listed information are considered sensitive information. The identity used for environment discovery only requires the reader role at the management group level to collect the required information. It does not require any data plane access to any resources.

The environment discovery data does not contain information for any Azure resources, resource groups.

To further enhance security, the pipelines are designed to encrypt the environment discovery artifact using AES (symmetric) encryption before storing the artifacts in pipeline artifact storage. The encryption keys are managed securely ensuring even when the artifact storage is compromised, the environment discovery data remains protected because it is encrypted at rest.

</details>

### How is the environment discovery data collected?

<details>

<summary>Click to expand the answer</summary>
Under the hood, the environment discovery data is collected purely using Azure Resource Graph (ARG) queries. No direct calls to Azure Resource Manager (ARM) REST APIs are made to collect the data. This design choice ensures that the environment discovery process is efficient and scalable, as ARG is optimized for querying large sets of Azure resources across multiple subscriptions and management groups. It also minimizes the permissions required for the identity used for environment discovery, as ARG queries can be performed with reader role at the management group level. No special permissions to any Azure resource providers are required.

</details>

### How is the Azure oAuth token handled during the environment discovery?

<details>

<summary>Click to expand the answer</summary>

The `Invoke-AzplEnvironmentDiscovery` cmdlet supports two ways of handling the Azure oAuth token:

- **Static token (recommended)**: A single token is passed to the cmdlet using the `-Token` parameter and used for all API calls. This speeds up the discovery and is more efficient when the Azure environment is not too large.
- **Token retrieved before each API call**: If the `-Token` parameter is not specified, the cmdlet retrieves a token from the current Az PowerShell session using `Get-AzAccessToken` before each API call. The Az PowerShell module serves the cached token and renews it when it is close to expiry, so the token does not expire during long running discoveries. Only consider this option when working in a large environment, where a static token may expire before the discovery completes.

In the Azure DevOps pipeline and GitHub Actions workflow, this behaviour is controlled by the `useStaticToken` property (default `true`) of each environment in the [ado-config.jsonc](../configurations/ado-config.jsonc) or [github-config.jsonc](../configurations/github-config.jsonc) file.

</details>

### Why does the environment discovery artifact need to be encrypted?

<details>

<summary>Click to expand the answer</summary>

When using the Cloud-hosted pipeline platforms such as Azure DevOps or GitHub Actions, the pipeline artifacts are stored in the cloud managed by the owner of the platform (Microsoft in this case). Although the pipeline artifact storage is generally secure, since the customer does not have direct control over the storage, to further enhance security, the environment discovery artifact is encrypted using a customer managed key before being stored in the pipeline artifact storage.

</details>

### How is the encryption key for the environment discovery artifact managed?

<details>

<summary>Click to expand the answer</summary>

For both Azure DevOps and GitHub Actions pipelines, the encryption keys used to encrypt the environment discovery artifacts are kept as secrets in the pipeline platform's secret management system (Azure Devops variable groups or GitHub Actions Secrets). With Azure DevOps, to further enhance security, you can also configure the variable group to use Azure Key Vault to manage the secrets.

The encryption keys can be disposed or updated by updating the secret in the pipeline platform's secret management system. After the encryption key is updated, the next environment discovery run will use the new encryption key to encrypt the artifact. Note that after the encryption key is updated, any previously generated environment discovery artifacts cannot be decrypted using the new key.

If you need to access the data in previously generated artifacts, you must use the old encryption key to decrypt them.

</details>

### Why are the environment discovery artifacts encrypted using AES (symmetric) and not RSA (asymmetric)?

<details>

<summary>Click to expand the answer</summary>

Although asymmetric encryption (e.g., RSA) provides advantages in key management and distribution, decrypting large files using asymmetric encryption can be computationally intensive and slow. Symmetric encryption algorithms like AES are generally faster and more efficient for encrypting and decrypting large files, making them more suitable for scenarios where performance is a concern. Thus, to optimize performance while ensuring data security, AES (symmetric) encryption is used for encrypting the environment discovery artifacts.

</details>

## Azure Policy

### The compliance rating for a specific security control is not matching my expectation, why is that?

<details>

<summary>Click to expand the answer</summary>

The security controls are mapped to each policy definition in the policy initiatives. To do so, firstly define the security controls in the `policyDefinitionGroups` section of the Policy Initiative JSON file. for example:

```json
"policyDefinitionGroups": [
  {
    "name": "ISO27001-2013_A.8.2.1",
    "additionalMetadataId": "/providers/Microsoft.PolicyInsights/policyMetadata/ISO27001-2013_A.8.2.1"
  },
  {
    "name": "CB-AZ-037"
  }
]
```

In the above example, the first policy definition group has `additionalMetadataId` property defined, which maps the policy definition group to a built-in policy metadata resource. The second policy definition group does not have the `additionalMetadataId` property defined, which means it is a custom security control (internal to the organization).

Once the security controls are defined in the `policyDefinitionGroups` section, you can then map the policy definition to the security controls by defining the `groupNames` property in each policy definition in the initiative. You can multiple policy definition group to a policy within the initiative. For example:

```json
"policyDefinitions": [
  {
    "policyDefinitionReferenceId": "TAG-001",
    "policyDefinitionId": "/providers/Microsoft.Management/managementGroups/MyMG/providers/Microsoft.Authorization/policyDefinitions/pol-sub-should-have-required-tag",
    "parameters": {
      "effect": {
        "value": "[parameters('TAG-001_Effect')]"
      },
      "tagName": {
        "value": "SolutionID"
      }
    },
    "groupNames": [
      "ISO27001-2013_A.8.2.1",
      "CB-AZ-037"
    ]
  }
]
```

Lastly, if custom security controls are in use, make sure they are defined in the custom security control JSON files and included in the wiki generation process.

For built-in controls, the AzPolicyLens module uses the `additionalMetadataId` property to aggregate the compliance data for the security control from all policy definitions mapped to the control.

For custom controls, the AzPolicyLens module uses the `name` property of the policy definition group to aggregate the compliance data for the security control from all policy definitions mapped to the control. It is important to ensure that the `name` property of the custom security control matches exactly with the name used in the custom security control JSON files.

</details>

### How to ensure the Initiative Categories column from the Analysis page Policy Control Coverage tables are populated correctly?

<details>

<summary>Click to expand the answer</summary>

Under the `POLICY CONTROL COVERAGE` section of the Analysis page, the `Initiative Categories` column in the tables is populated based on the `category` property defined in the built-in policy metadata resources.

![Initiative Categories Column](../images/faq-initiative-category.png)

To ensure the `Initiative Categories` column is populated correctly, make sure `category` metadata is correctly defined for each policy initiative. `Category` is one of the commonly used metadata properties for Azure Policy. It is recommended that all the commonly used metadata properties listed from [Microsoft's documentation](https://learn.microsoft.com/azure/governance/policy/concepts/definition-structure-basics#common-metadata-properties) are defined in your custom policy definitions and initiatives.

</details>

### What recommendations are provided by the wiki, and how do I resolve them?

<details>

<summary>Click to expand the answer</summary>

The `RECOMMENDATIONS` section of the Analysis page in the detailed wiki lists the areas of improvement identified in your environment. Only the recommendations that apply to your environment are displayed.

**Policy Assignment Recommendations:**

| Recommendation | When is it displayed? | How to resolve it |
| :------------- | :-------------------- | :---------------- |
| Directly Assigned Policy Definitions | Policy definitions are assigned directly to management groups or subscriptions, instead of being assigned as part of a policy initiative. | Group the related policy definitions into policy initiatives and assign the initiatives instead. |

**Policy Initiative Recommendations:**

| Recommendation | When is it displayed? | How to resolve it |
| :------------- | :-------------------- | :---------------- |
| Policy Initiatives with Syntax Validation Failures | One or more `AzPolicyTest` syntax tests have failed for the initiative. | Review the test results on the initiative page and fix the errors. For built-in initiatives, consider replacing them with a custom initiative that contains the fixes. |
| Assigned Deprecated Policy Initiatives | An assigned initiative has the `deprecated` metadata property set to `true`. | Replace it with the up-to-date initiative, or remove the assignment if it is no longer required. |
| Unassigned Custom Policy Initiatives | A custom initiative is not assigned anywhere. | Delete the initiative if it is no longer required. |
| Unused Policy Definition Groups | A policy definition group is defined in a custom initiative, but is not used by any of its member policies. | Remove the group from the initiative, or map it to the relevant member policies. |
| Undefined Security Controls in Custom Policy Initiatives | A policy definition group in a custom initiative is not mapped to a built-in or custom security control. | Add the `additionalMetadataId` property to the group to map it to a built-in security control, or [create a custom security control](how-to/custom-security-control-catalog.md) with the same name as the group. |
| Mismatch Policy Definition Group Names | Policy definition groups in custom initiatives are mapped to the same built-in security control, but have different names. | Use the same group name for the same security control across all custom initiatives. |
| Old Built-in Initiative Versions in Use | An assignment uses an older version of a built-in initiative. | Review the changes on the initiative page, then update the `definitionVersion` property of the assignment. |

**Policy Definition Recommendations:**

| Recommendation | When is it displayed? | How to resolve it |
| :------------- | :-------------------- | :---------------- |
| Policy Definitions with Syntax Validation Failures | One or more `AzPolicyTest` syntax tests have failed for the definition. | Review the test results on the definition page and fix the errors. For built-in definitions, consider replacing them with a custom definition that contains the fixes. |
| Assigned Deprecated Policy Definitions | A definition that is assigned directly, or as part of an initiative, has the `deprecated` metadata property set to `true`. | Replace it with the up-to-date definition, or remove it if it is no longer required. |
| Unassigned Custom Policy Definitions | A custom definition is not assigned directly or as part of an assigned initiative. | Delete the definition if it is no longer required. |
| Old Built-in Definition Versions in Use | An assignment or initiative uses an older version of a built-in definition. | Review the changes on the definition page, then update the `definitionVersion` property of the assignment, or of the member policy in the custom initiative. |

:memo: **Note:** Built-in initiatives can also reference older versions of built-in definitions. You cannot change these references because built-in initiatives are maintained by Microsoft. Check if a newer version of the initiative is available.

The comparison between the older and the latest version is only displayed on the initiative pages when the `compareBuiltInInitiativeVersions` parameter is set to `$true`. It is displayed on the definition pages by default.

For more information about how older versions are selected, see [Policy definition ID and version](https://learn.microsoft.com/azure/governance/policy/concepts/assignment-structure#policy-definition-id-and-version).

</details>

### How does the wiki know which policy definitions and initiatives are deprecated?

<details>

<summary>Click to expand the answer</summary>

The AzPolicyLens module determines whether a policy definition or initiative is deprecated based on the `deprecated` metadata property defined in the policy definition or initiative JSON file. If the `deprecated` property is set to `true`, the policy definition or initiative is considered deprecated.

`deprecated` is one of the commonly used metadata properties for Azure Policy. It is recommended that all the commonly used metadata properties listed from [Microsoft's documentation](https://learn.microsoft.com/azure/governance/policy/concepts/definition-structure-basics#common-metadata-properties) are defined in your custom policy definitions and initiatives.

</details>

### What can I do if the built-in policy metadata is incorrect, missing or inconsistent for a given framework?

<details>

<summary>Click to expand the answer</summary>

You may find the built-in policy metadata for a specific framework provided by Microsoft is incorrect, incomplete, or inconsistent. In such cases, you can create custom policy definitions and initiatives with the correct metadata and use them instead of the built-in ones. This allows you to maintain accurate and consistent policy documentation for your organization.

For example, you may define the `ISO/IEC 27001:2022` as a custom security control framework by defining each control in the framework as json files in the custom security control folder. You can then create map to the controls to policy definitions in Policy Initiative's JSON configuration.
</details>

### What can I do if the built-in policy initiative that I use does not have the security control mapping for the framework I need?

<details>

<summary>Click to expand the answer</summary>

You can consider replacing the built-in initiative with a custom policy initiative. You can define the security control mapping as per your requirements.

</details>

### How do I define custom security controls for my organization's specific framework?

<details>

<summary>Click to expand the answer</summary>

You can define each custom security control in a JSON file. Please refer to the [Create Custom Security Control Catalog](how-to/custom-security-control-catalog.md) guide for detailed instructions on how to create custom security control definitions and import them when generating the policy wiki.

</details>

## Azure DevOps Wikis

### Can I use a single Azure DevOps project to host multiple policy documentation wikis for different environments and different teams?

<details>

<summary>Click to expand the answer</summary>

Yes, you can use a single Azure DevOps project to host multiple policy documentation wikis for different environments and different teams. Each wiki can be created in a separate Git repository within the same Azure DevOps project. You can configure the Wiki access for different teams by assigning appropriate permissions to the Git repositories hosting the wikis.

Azure DevOps users can only access the wikis they have been granted permissions to, ensuring that sensitive policy documentation is only accessible to authorized users.

</details>

### What type of Azure DevOps license is required to access the policy documentation wikis?

<details>

<summary>Click to expand the answer</summary>

Since the Policy Documentation are published as code wiki in the Azure DevOps project, each user accessing the wiki must have the `Basic` license in the Azure DevOps organization where the wiki is hosted. The free `Stakeholder` license does not provide access to code wikis.

</details>

## GitHub Wikis

### What are the limitations of GitHub wikis for large Azure environments?

<details>

<summary>Click to expand the answer</summary>

**We recommend using Azure DevOps wikis for large Azure environments**, especially if you have a large number of policy resources or have assigned large built-in policy initiatives, such as the regulatory compliance initiatives.

GitHub wikis have the following limitations:

| Limitation | GitHub wiki | Azure DevOps wiki |
| :--------- | :---------- | :---------------- |
| Page size | Only the first 500 KiB of a page is displayed. The rest is truncated without any warning. | The [maximum page file size](https://learn.microsoft.com/en-us/azure/devops/project/wiki/wiki-file-structure?view=azure-devops) is 18 MB. |
| Number of files | There is a [soft limit of 5,000 files](https://docs.github.com/en/communities/documenting-your-project-with-wikis/about-wikis) per wiki. Some pages may be inaccessible if the limit is exceeded. | Not specified in the Azure DevOps wiki documentation. |
| Embedding other files | [Transclusion is not supported](https://docs.github.com/en/communities/documenting-your-project-with-wikis/editing-wiki-content). Large content, such as the JSON definitions, cannot be stored in a separate file and embedded in the page to reduce the page size. | Not required for the page size, because the maximum page file size is much larger. |

AzPolicyLens creates a separate page for each policy assignment, definition, initiative, exemption, security control and subscription. The number of files in the wiki therefore grows with the size of your environment.

To check the number of files in an existing GitHub wiki, run the following command from the root directory of the cloned wiki repository:

```powershell
(git ls-files).Count
```

If you need to use GitHub wikis for a large environment, consider creating separate wikis that are scoped to a child management group or a subset of subscriptions. This reduces the number of files in each wiki, but it does not reduce the size of the individual initiative pages.

:memo: **Note:** Before choosing Azure DevOps wikis, make sure your users have the [required Azure DevOps license](#what-type-of-azure-devops-license-is-required-to-access-the-policy-documentation-wikis).

For more information about the page size limitation, see [Why is the content at the end of a large GitHub wiki page missing?](#why-is-the-content-at-the-end-of-a-large-github-wiki-page-missing)

</details>

### Some sections of the GitHub wiki are not rendering the font color correctly, why is that?

<details>

<summary>Click to expand the answer</summary>

Looks like the font color is not rendered when you use the back button on the browser to navigate back to a wiki page. This is a known issue with GitHub wikis. To work around this issue, you can refresh the wiki page after navigating back to it using the back button. This should correctly render the font colors.

</details>

### Why is the content at the end of a large GitHub wiki page missing?

<details>

<summary>Click to expand the answer</summary>

GitHub does not display any content beyond the first 500 KiB of a wiki page. The rest of the page is truncated without any warning. GitHub documents the same limit for [README files](https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/customizing-your-repository/about-readmes).

This mostly affects the detailed pages for large built-in policy initiatives, such as the regulatory compliance initiatives. These pages contain the full JSON definition of the initiative, as well as the definitions of any older versions that are currently assigned. The sections located towards the end of the page may be missing, for example:

- The JSON definitions of the older versions
- The comparison between the older versions and the latest version, if the page is very large or contains multiple older versions (when the `compareBuiltInInitiativeVersions` parameter is set to `$true`)

The comparison is placed before the JSON definition of each older version to reduce the chance of it being truncated.

This is a limitation of how GitHub displays the page. The generated Markdown file in the wiki repository is still complete. To view the missing content, clone the wiki repository and open the Markdown file in an editor such as Visual Studio Code.

To find the affected pages, run the following PowerShell command from the root directory of the cloned wiki repository:

```powershell
Get-ChildItem -Filter '*.md' | Where-Object { $_.Length -gt 500KB } | Select-Object Name, Length
```

If you need to view these large pages in full from the browser, use an Azure DevOps wiki instead. For more information, see [What are the limitations of GitHub wikis for large Azure environments?](#what-are-the-limitations-of-github-wikis-for-large-azure-environments)

</details>

### Understanding the different authentication methods for GitHub Actions Workflow to push the generated wiki content to the GitHub repositories

<details>

<summary>Click to expand the answer</summary>

The GitHub Actions Workflow can use Personal Access Tokens (PAT), account-level SSH keys, or repository-level deploy keys to authenticate and push the generated wiki content to the GitHub repositories.

- **Personal Access Token (PAT)**: A PAT is a token that you generate in your GitHub account with specific permissions. It is used to authenticate the workflow and grant it access to the repositories where the wiki content will be pushed. The PAT should have `Read and write` permissions for `Commit statuses` and `Contents`.

- **Account Level SSH Key**: An SSH key can be added to the GitHub account used by the workflow. The workflow can then use the SSH key to authenticate and push the generated wiki content to the repositories.

- **Repository Level Deploy Key**: A deploy key is an SSH key that is associated with a specific repository. The workflow can use the deploy key to authenticate and push the generated wiki content to the specific repository.

The choice between these methods depends on your organization's security policies and preferences. Some organizations may have restricted access or maximum lifespan for PATs, while others may have restricted use of SSH keys for authentication.

The table below summarizes the differences between the three authentication methods:

| Authentication Method | Description | Setup Complexity | Pros | Cons |
| :-------------------- | :---------- |:---------------: | :---- | :----|
| Personal Access Token (PAT) | A token generated in your GitHub account with specific permissions. | Low | - Granular control over permissions<br>- Can be easily revoked or regenerated<br>- Can be used across multiple repositories | - Requires management of token expiration and rotation<br>- If compromised, can be used to access all repositories the token has access to |
| Account Level SSH Key | An SSH key added to the GitHub account used by the workflow. | Medium | - Can be used across multiple repositories<br>- Can be easily revoked or regenerated | - Cannot scope permissions to a subset of repositories <br>- Inherits all permissions of the user<br>- If compromised, can be used to access all repositories the user has access to |
| Repository Level Deploy Key | An SSH key associated with a specific repository. | High | - Can be restricted to a specific repository<br>- Can be easily revoked or regenerated | - Cannot be used across multiple repositories<br>- If compromised, can be used to access the specific repository it is associated with |

Although all three methods provide secure authentication for the GitHub Actions Workflow to push the generated wiki content to the GitHub repositories, a fine-grained Personal Access Token (PAT) is generally recommended because it allows for more granular control over the permissions granted to the workflow as well as limiting accesses to specific repositories. This can help reduce the risk in case the PAT is compromised.

On the other hand, account level SSH keys are associated to a specific GitHub user and you cannot configure a subset of repositories and permissions for the SSH key. If the SSH key is compromised, it can be used to access all repositories that the user has access to.

Repository level deploy keys addresses the security concern of account level SSH keys by restricting the access to a specific repository. However, it requires more setup and management overhead as you need to create and manage separate deploy keys for each repository.

:memo: **Note:** GitHub app provides another authentication method in GitHub, but it does not currently support authenticating to wiki repositories. Therefore, it is not a suitable option for the GitHub Actions Workflow at this stage.

You can configure a mixture of the above authentication methods for different wiki repositories based on your preferences. When all three methods are configured, the order of precedence for authentication is as follows:

1. Repository Level Deploy Key
2. Personal Access Token (PAT)
3. Account Level SSH Key

Account Level SSH key is the least preferred method because it is the least secured method among the three. It is recommended to use either Personal Access Token (PAT) or Repository Level Deploy Key for better security.

</details>

## Other Questions

### Why are the hidden tags and metadata not included in the basic wiki page style?

<details>

<summary>Click to expand the answer</summary>

It is a common practice for the cloud platform teams to use hidden tags to store information about the resources that are not intended to be visible to end users (application teams in this case) from the Azure portal. Including the hidden tags ain the basic wiki page style may lead to unintended exposure of information that are supposed to be hidden from end users.

Although Azure Policy resources do not support tags, they do support metadata which serves the same purpose. Some customers may have adopted this practice and implemented similar patterns for policy resources by using `hidden-` or `hidden_` prefixes for metadata names to indicate that the metadata should be hidden from end users.

To respect this common practice, the basic wiki page style excludes hidden tags and metadata to prevent unintended exposure these information to the application teams.

</details>

### How often should I run the environment discovery to keep the policy documentation up-to-date?

<details>

<summary>Click to expand the answer</summary>

The frequency of running the environment discovery depends on how the policy wikis are consumed and how quickly users expect changes to be made to the wiki.

We recommend you configure the pipeline to run several times a day. The first run can be scheduled before the start of the business hours (i.e. 7:00 AM local time) to ensure the wiki is up-to-date at the start of the business day. Subsequent runs can be scheduled to run several hours apart until the end of the business day.

If you don't expect people to access the wiki outside of business hours, you can avoid scheduling runs during non-business hours to reduce unnecessary pipeline runs.

If your organization operates across multiple time zones, you may want to schedule additional runs to ensure the wiki is updated during the business hours of different regions.

</details>

### What browsers are tested for viewing the policy documentation wikis?

<details>

<summary>Click to expand the answer</summary>

The policy documentation wikis are tested and verified to work correctly on the latest versions of the following browsers:

- Google Chrome
- Chromium-based browsers (e.g., Microsoft Edge, Brave, etc.)
- Apple Safari

Although not explicitly tested, the wikis should also work correctly any other modern browsers that support standard Markdown rendering.

</details>

### Where can I find more information about AzPolicyLens?

<details>

<summary>Click to expand the answer</summary>

You can find more information about AzPolicyLens on the [AzPolicyLens GitHub repository](https://aka.ms/AzPolicyLens).

If you have further questions, you can raise an issue in the GitHub repository.

</details>
