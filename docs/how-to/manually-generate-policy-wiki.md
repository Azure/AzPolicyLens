# How to Manually Generate Policy Wiki

This document provides instructions on how to manually generate a policy wiki without using Azure DevOps Pipelines or GitHub Actions.

## Prerequisites

### PowerShell

PowerShell 7.0 or later is required by the AzPolicyLens PowerShell modules.

### Azure CLI or Az PowerShell Module

You will need to sign in to Azure and generate an Azure OAuth token for the environment discovery process. You can use either the Azure CLI or the Az PowerShell module. When working in a large environment, the Az PowerShell module also allows the `Invoke-AzplEnvironmentDiscovery` cmdlet to retrieve a new token before each API call (see step 4).

### AzPolicyLens PowerShell Modules

The AzPolicyLens PowerShell modules are required for the wiki generation process. Please ensure you have version 3.0.0 or later installed. You can install them using the following command:

```powershell
Install-Module -Name AzPolicyLens -RequiredVersion 3.0.0 -Force -Scope CurrentUser
```

This command will install the AzPolicyLens wrapper module, which will install the following required modules:

- `AzPolicyLens.Discovery`
- `AzPolicyLens.Wiki`
- `AzPolicyTest`

### Git

You will need Git installed on your machine if you store the generated wiki in a git repository.

## Instructions

1. **Optional: Clone the Wiki Repository**

   If you are storing the generated wiki in a git repository, clone the wiki repository to your local machine using Git.

   ```powershell
   git clone <URL of the wiki repository>
   ```

2. **Optional: Generate Encryption Key**

   If you would like to encrypt the environment discovery artifact and do not already have an encryption key, you can generate one using the instructions in the [Create Encryption Key for Environment Discovery Artifact](encryption-key-environment-discovery.md) guide.

3. **Log In to Azure**

   - Using Azure CLI:

     ```powershell
     az login
     ```

   - Using Az PowerShell Module:

     ```powershell
     Connect-AzAccount
     ```

4. **Generate Azure OAuth Token (Recommended)**

   Passing a single static token to the environment discovery speeds up the discovery and is more efficient when the Azure environment is not too large.

   In a large environment, the static token may expire before the discovery completes. Only in this case, consider skipping this step when using the Az PowerShell module. `Invoke-AzplEnvironmentDiscovery` then retrieves a token from the current Az PowerShell session using `Get-AzAccessToken` before each API call.

   - Using Azure CLI:

     ```powershell
     $token = az account get-access-token --resource="https://management.azure.com/" --query "accessToken" -o tsv
     ```

   - Using Az PowerShell Module:

     ```powershell
     $token = ConvertFrom-SecureString (Get-AzAccessToken -ResourceUrl 'https://management.azure.com/').token -AsPlainText
     ```

5. **Define Mandatory Variables in PowerShell**

   Define the following mandatory variables for the wiki generation process:

   - Specify the name (ID) of the top-level management group.

     ```powershell
     $mg = "<e.g. ContosoRoot>" # Top-level management group name (ID), not the display name
     ```

   - Specify the title for the generated policy wiki.

     ```powershell
     $policyWikiTitle = "<e.g. Policy Documentation Wiki>" # Title of the generated wiki, change as needed
     ```

   - Specify the wiki style (`ado` or `github`) and page style (`detailed` or `basic`) for the generated wiki.

     ```powershell
     $wikiStyle = "<github or ado>"
     $pageStyle = "<detailed or basic>"
     ```

   - Specify the path where you want to save the generated wiki. This can be the local clone of your wiki repository. The directory must already exist.

     ```powershell
     $WikiRepositoryPath = "<Path to the local clone of the wiki repository>"
     ```

   - Specify the directory path for storing the environment discovery artifact. The directory must already exist. Do not use a directory inside the wiki repository, otherwise the artifact may be committed to the wiki.

     ```powershell
     $discoveryFileDirectory = "<Directory path to save the environment discovery artifact>"
     ```

   - Specify the file base name for the environment discovery artifact. The artifact is saved as `<file base name>.zip` in the directory specified above.

     ```powershell
     $discoveryFileBaseName = 'discovery-artifact'
     $discoveryFile = Join-Path $discoveryFileDirectory ($discoveryFileBaseName + '.zip')
     ```

6. **Define Optional Variables in PowerShell**

   Define the following variables if required. Skip the ones you do not need.

   - Specify the path to the encryption key file you generated earlier, if you want to encrypt the environment discovery artifact.

     ```powershell
     $encryptionFilePath = "<Path to the encryption key file>"
     ```

   - Specify the number of days before an exemption expires to show a warning in the wiki. The value must be between 7 and 90. The default value is 30 days.

     ```powershell
     $ExemptionExpiresOnWarningDays = 30 # Number of days before exemption expiration to show warning
     ```

   - Specify the compliance percentage threshold to show a warning in the wiki. The value must be between 1 and 99. The default value is 80%, which means a compliance percentage below 80% is shown in red, 80% or above but below 100% is shown in yellow, and 100% is shown in green.

     ```powershell
     $ComplianceWarningPercentageThreshold = 80 # Compliance percentage threshold to show warning
     ```

   - Specify the path to the custom security control definitions, if you want to include custom security controls in the generated wiki. The example below must be run from within your local clone of the AzPolicyLens repository.

     ```powershell
     $gitRoot = git rev-parse --show-toplevel
     $CustomSecurityControlPath = Join-Path $gitRoot 'security-controls' # Path to custom security control definitions, change as needed
     ```

   - Strongly recommended: Define the additional built-in policy metadata configurations. This allows you to build a more complete catalog for the desired security frameworks in the generated policy wiki. Refer to the [Define Additional Built-In Policy Metadata](additional-built-in-policy-metadata.md) guide for more details.

     ```powershell
     $additionalBuiltInPolicyMetadataConfig = @()
     #change the configurations as needed. i.e.:
     $additionalBuiltInPolicyMetadataConfig += @{
       framework = 'ISO 27001:2013'
       policyMetadataNameRegex = '^ISO27001-2013_A' # name starts with 'ISO27001-2013_A'
     }
     $additionalBuiltInPolicyMetadataConfig += @{
       framework = 'Microsoft Cloud Security Benchmark V3.0'
       policyMetadataNameRegex = '^Azure_Security_Benchmark_v3\.0' # name starts with 'Azure_Security_Benchmark_v3.0'
     }
     ```

7. **Import AzPolicyLens Modules**

   ```powershell
   Import-Module AzPolicyLens
   ```

8. **Invoke Environment Discovery**

   ```powershell
   $DiscoveryParams = @{
     TopLevelManagementGroupName = $mg
     OutputFileDirectory = $discoveryFileDirectory
     OutputFileBaseName = $discoveryFileBaseName
   }
   if ($token) {
     $DiscoveryParams.Add('Token', $token) #Omit only in large environments, see step 4
   }
   if ($encryptionFilePath) {
     $DiscoveryParams.Add('EncryptionKeyFilePath', $encryptionFilePath)
   }
   if ($additionalBuiltInPolicyMetadataConfig) {
     $DiscoveryParams.Add('additionalBuiltInPolicyMetadataConfig', $additionalBuiltInPolicyMetadataConfig)
   }
   Invoke-AzplEnvironmentDiscovery @DiscoveryParams
   ```

9. **Optional: Examine the Environment Discovery Data**

   You can examine the generated environment discovery artifact to ensure it contains the expected data.

   ```powershell
   $importParams = @{
     FilePath = $discoveryFile
   }
   if ($encryptionFilePath) {
     $importParams.Add('EncryptionKeyFilePath', $encryptionFilePath)
   }
   $environmentDiscoveryData = Import-AzplEnvironmentDiscovery @importParams -Verbose
   $environmentDiscoveryData | Format-List
   ```

10. **Optional: Pull Latest Changes from Wiki Repository**

    If you are storing the generated wiki in a git repository, pull the latest changes from the remote repository before generating the wiki to avoid potential conflicts.

    ```powershell
    Push-Location $WikiRepositoryPath #navigate to wiki repo
    git pull #pull latest changes
    Pop-Location #return to original directory
    ```

11. **Generate the Policy Wiki**

    ```powershell
    $GenerateWikiParams = @{
      DiscoveryDataImportFilePath = $discoveryFile
      Title = $policyWikiTitle
      BaseOutputPath = $WikiRepositoryPath
      WikiStyle = $wikiStyle
      PageStyle = $pageStyle
      compareBuiltInDefinitionVersions = $true #Optional, default value is $true. Show the differences between the older versions of the built-in policy definitions in use and the latest version
      compareBuiltInInitiativeVersions = $false #Optional, default value is $false. Same as above for built-in policy initiatives. This can take a long time for large initiatives
    }
    #add the optional parameters only when they are defined in step 6
    if ($encryptionFilePath) {
      $GenerateWikiParams.Add('EncryptionKeyFilePath', $encryptionFilePath)
    }
    if ($ExemptionExpiresOnWarningDays) {
      $GenerateWikiParams.Add('ExemptionExpiresOnWarningDays', $ExemptionExpiresOnWarningDays)
    }
    if ($ComplianceWarningPercentageThreshold) {
      $GenerateWikiParams.Add('ComplianceWarningPercentageThreshold', $ComplianceWarningPercentageThreshold)
    }
    if ($CustomSecurityControlPath) {
      $GenerateWikiParams.Add('CustomSecurityControlPath', $CustomSecurityControlPath)
    }

    Write-Host "Creating $pageStyle $wikiStyle wiki" -ForegroundColor "Green"
    New-AzplDocumentation @GenerateWikiParams -Verbose
    ```

12. **Optional: Commit and Push Changes to Wiki Repository**

    If you are storing the generated wiki in a git repository, commit the changes and push them to the remote repository after generating the wiki.

    ```powershell
    Push-Location $WikiRepositoryPath
    git add -A
    git commit -m "Updated policy wiki"
    git push
    git status
    Pop-Location
    ```
