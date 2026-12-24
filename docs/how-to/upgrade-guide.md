# Upgrade Guide

## How to Upgrade from v2.3.3 to v3.0.0

Version 3.0.0 adds built-in policy version comparisons to generated wiki pages and allows environment discovery to use refreshed Azure access tokens. Update the shared files first, then apply the instructions for your pipeline platform.

### Common files and settings

1. Create a feature branch for the upgrade. When merging the v3.0.0 files listed in this guide, keep your existing environment-specific values, such as management group names, service connections and secret names.
2. In [settings.yml](../../settings.yml), set `AzPolicyLensModuleVersion` to `3.0.0`. The built-in definition and initiative version comparisons require version 3.0.0 or later.
3. Update these shared scripts to v3.0.0:
   - [environment-discovery.ps1](../../scripts/environment-discovery.ps1): accepts the `UseStaticToken` parameter.
   - [generate-wiki-pages.ps1](../../scripts/generate-wiki-pages.ps1): accepts the two version comparison parameters.
4. Preserve your existing [additional-policy-metadata-config.jsonc](../../configurations/additional-policy-metadata-config.jsonc) and other custom configuration values.

The default comparison settings are `compareBuiltInDefinitionVersions: true` and `compareBuiltInInitiativeVersions: false`. Comparing initiative versions can take a long time for large initiatives.

### Azure DevOps configuration

1. Update these Azure DevOps templates to v3.0.0:
   - [template-stage-policy-doc-environment-discovery.yml](../../.azuredevops/templates/template-stage-policy-doc-environment-discovery.yml): reads the environment configuration and passes `UseStaticToken`.
   - [template-stage-policy-doc-generate-wiki.yml](../../.azuredevops/templates/template-stage-policy-doc-generate-wiki.yml): passes the version comparison settings.
2. Update [ado-policy-doc-parse-config-file.ps1](../../scripts/ado-policy-doc-parse-config-file.ps1) to v3.0.0. This script reads the new settings from the configuration file and passes them to the pipeline. The pipeline fails if this script is not updated.
3. Update these configuration files to v3.0.0, retaining your current environment and wiki entries:
   - [ado-config.jsonc](../../configurations/ado-config.jsonc)
   - [ado-config.schema.json](../../configurations/ado-config.schema.json)
4. For each environment in `ado-config.jsonc`, optionally set `useStaticToken`. It defaults to `true`. Set it to `false` only if discovery in a large environment may outlast the token lifetime.
5. For each wiki entry, optionally set `compareBuiltInDefinitionVersions` and `compareBuiltInInitiativeVersions`. These default to `true` and `false`, respectively.

No changes are required in [azure-pipelines-policy-documentation.yml](../../.azuredevops/pipelines/azure-pipelines-policy-documentation.yml).

### GitHub configuration

1. Update these GitHub workflow files to v3.0.0:
   - [policy-documentation.yml](../../.github/workflows/policy-documentation.yml): passes the version comparison settings.
   - [policyDocDiscovery/action.yml](../../.github/actions/templates/policyDocDiscovery/action.yml): reads the environment configuration for `useStaticToken`.
   - [policyDocGenerateWiki/action.yml](../../.github/actions/templates/policyDocGenerateWiki/action.yml): passes the version comparison settings to wiki generation.
2. Update [github-policy-doc-parse-config-file.ps1](../../scripts/github-policy-doc-parse-config-file.ps1) to v3.0.0. This script reads the new settings from the configuration file and passes them to the workflow. The workflow fails if this script is not updated.
3. Update these configuration files to v3.0.0, retaining your current environment and wiki entries and secret names:
   - [github-config.jsonc](../../configurations/github-config.jsonc)
   - [github-config.schema.json](../../configurations/github-config.schema.json)
4. For each environment in `github-config.jsonc`, optionally set `useStaticToken`. It defaults to `true`. Set it to `false` only if discovery in a large environment may outlast the token lifetime.
5. For each wiki entry, optionally set `compareBuiltInDefinitionVersions` and `compareBuiltInInitiativeVersions`. These default to `true` and `false`, respectively.

### Test

Test the upgrade from the feature branch before merging it into the default branch.

To test the new module version locally first, follow the steps in [How to Manually Generate Policy Wiki](manually-generate-policy-wiki.md). This does not test the pipeline files.

:bulb: Before testing, confirm the pipeline YAML and configuration include a non-production environment. If they do not, create separate non-production wiki repositories, then add a non-production environment to the pipeline YAML and configuration file that publishes to those repositories. Do not use production wiki repositories for feature-branch testing.

1. Commit and push the v3.0.0 changes to the feature branch.
2. Run the pipeline for your platform from the feature branch:
   - **Azure DevOps:** Queue the pipeline and select the feature branch.
   - **GitHub Actions:** Run the workflow manually with the feature branch selected.
3. Confirm the discovery and wiki generation jobs succeed. By default, production stages only run from the default branch, so they are skipped.
4. Confirm the non-production wiki is updated. Version comparisons only appear for built-in definitions and initiatives where an older version is in use.
5. Merge the changes into the default branch. The production wikis are updated on the next scheduled run, or you can run the pipeline manually from the default branch.
