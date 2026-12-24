<#
===============================================================================================
AUTHOR: Tao Yang
DATE: 11/09/2025
NAME: AzPolicyLens.Wiki.Utility.Helper.psm1
VERSION: 2.0.0
COMMENT: this nested module contains the utility helper functions for AzPolicyLens.Wiki module
===============================================================================================
#>

#function to get the current UTC time
function getCurrentUTCString {
  "$([DateTime]::UtcNow.ToString('u')) UTC"
}

#function to clean JSON string by removing null properties
function RemoveNullPropertiesFromJson {
  [CmdletBinding()]
  [OutputType([string])]
  param (
    [Parameter(Mandatory = $true, ValueFromPipeline = $true)]
    [string]$JsonString,

    [Parameter(Mandatory = $false)]
    [switch]$Recurse,

    [Parameter(Mandatory = $false)]
    [switch]$RemoveEmptyArrays,

    [Parameter(Mandatory = $false)]
    [switch]$RemoveEmptyStrings,

    [Parameter(Mandatory = $false)]
    [int]$Depth = 99
  )

  process {
    try {
      # Convert JSON string to PSCustomObject
      $jsonObject = $JsonString | ConvertFrom-Json

      # Remove null properties
      $cleanedObject = RemoveNullProperties -InputObject $jsonObject -Recurse:$Recurse -RemoveEmptyArrays:$RemoveEmptyArrays -RemoveEmptyStrings:$RemoveEmptyStrings

      # Convert back to JSON
      $cleanedJson = $cleanedObject | ConvertTo-Json -Depth $Depth

      return $cleanedJson
    } catch {
      Write-Error "[$(getCurrentUTCString)]: Failed to process JSON: $_"
      return $JsonString
    }
  }
}


#function to remove null properties from a JSON object
function RemoveNullProperties {
  [CmdletBinding()]
  [OutputType([PSCustomObject])]
  param (
    [Parameter(Mandatory = $true, ValueFromPipeline = $true)]
    [PSCustomObject]$InputObject,

    [Parameter(Mandatory = $false)]
    [switch]$Recurse,

    [Parameter(Mandatory = $false)]
    [switch]$RemoveEmptyArrays,

    [Parameter(Mandatory = $false)]
    [switch]$RemoveEmptyStrings
  )

  process {
    $result = [PSCustomObject]@{}

    foreach ($property in $InputObject.PSObject.Properties) {
      $propertyName = $property.Name
      $propertyValue = $property.Value

      # Skip null values
      if ($null -eq $propertyValue) {
        Write-Verbose "[$(getCurrentUTCString)]: Removing null property '$propertyName'" -Verbose:($PSCmdlet.MyInvocation.BoundParameters["Verbose"].IsPresent -eq $true)
        continue
      }

      # Skip empty strings if requested
      if ($RemoveEmptyStrings -and $propertyValue -is [string] -and [string]::IsNullOrWhiteSpace($propertyValue)) {
        Write-Verbose "[$(getCurrentUTCString)]: Removing empty string property '$propertyName'" -Verbose:($PSCmdlet.MyInvocation.BoundParameters["Verbose"].IsPresent -eq $true)
        continue
      }

      # Skip empty arrays if requested
      if ($RemoveEmptyArrays -and $propertyValue -is [array] -and $propertyValue.Count -eq 0) {
        Write-Verbose "[$(getCurrentUTCString)]: Removing empty array property '$propertyName'" -Verbose:($PSCmdlet.MyInvocation.BoundParameters["Verbose"].IsPresent -eq $true)
        continue
      }

      # Handle nested objects recursively if requested
      if ($Recurse -and $propertyValue -is [PSCustomObject]) {
        $cleanedValue = RemoveNullProperties -InputObject $propertyValue -Recurse:$Recurse -RemoveEmptyArrays:$RemoveEmptyArrays -RemoveEmptyStrings:$RemoveEmptyStrings

        # Only add the property if the cleaned object has properties, or if it was already empty
        if (@($cleanedValue.PSObject.Properties).Count -gt 0 -or @($propertyValue.PSObject.Properties).Count -eq 0) {
          Write-Verbose "[$(getCurrentUTCString)]: Adding cleaned object property '$propertyName'" -Verbose:($PSCmdlet.MyInvocation.BoundParameters["Verbose"].IsPresent -eq $true)
          Add-Member -InputObject $result -MemberType NoteProperty -Name $propertyName -Value $cleanedValue -Force
        }
      }
      # Handle hashtables (like OrderedDictionary) recursively if requested
      elseif ($Recurse -and $propertyValue -is [System.Collections.IDictionary]) {
        $cleanedHashtable = [ordered]@{}

        foreach ($key in $propertyValue.Keys) {
          $value = $propertyValue[$key]
          if ($null -ne $value) {
            if ($value -is [PSCustomObject]) {
              $cleanedValue = RemoveNullProperties -InputObject $value -Recurse:$Recurse -RemoveEmptyArrays:$RemoveEmptyArrays -RemoveEmptyStrings:$RemoveEmptyStrings
              if ($cleanedValue.PSObject.Properties.Count -gt 0) {
                $cleanedHashtable[$key] = $cleanedValue
              }
            } else {
              $cleanedHashtable[$key] = $value
            }
          }
        }

        if ($cleanedHashtable.Count -gt 0) {
          Write-Verbose "[$(getCurrentUTCString)]: Adding cleaned hashtable property '$propertyName'" -Verbose:($PSCmdlet.MyInvocation.BoundParameters["Verbose"].IsPresent -eq $true)
          Add-Member -InputObject $result -MemberType NoteProperty -Name $propertyName -Value $cleanedHashtable -Force
        }
      }
      # Handle arrays containing objects recursively if requested
      elseif ($Recurse -and $propertyValue -is [array]) {
        $cleanedArray = @()

        foreach ($item in $propertyValue) {
          if ($item -is [PSCustomObject]) {
            $cleanedItem = RemoveNullProperties -InputObject $item -Recurse:$Recurse -RemoveEmptyArrays:$RemoveEmptyArrays -RemoveEmptyStrings:$RemoveEmptyStrings
            if (@($cleanedItem.PSObject.Properties).Count -gt 0 -or @($item.PSObject.Properties).Count -eq 0) {
              $cleanedArray += $cleanedItem
            }
          } elseif ($null -ne $item) {
            $cleanedArray += $item
          }
        }

        # Only add the array if it's not empty or if we're not removing empty arrays
        if ($cleanedArray.Count -gt 0 -or -not $RemoveEmptyArrays) {
          Write-Verbose "[$(getCurrentUTCString)]: Adding cleaned array property '$propertyName'" -Verbose:($PSCmdlet.MyInvocation.BoundParameters["Verbose"].IsPresent -eq $true)
          Add-Member -InputObject $result -MemberType NoteProperty -Name $propertyName -Value $cleanedArray -Force
        }
      } else {
        # Add the property as-is
        Write-Verbose "[$(getCurrentUTCString)]: Adding property '$propertyName'" -Verbose:($PSCmdlet.MyInvocation.BoundParameters["Verbose"].IsPresent -eq $true)
        Add-Member -InputObject $result -MemberType NoteProperty -Name $propertyName -Value $propertyValue -Force
      }
    }

    return $result
  }
}

#function to recursively sort the properties of an object converted from JSON by name. The order of array items is preserved because it can be significant.
function sortJsonProperties {
  [CmdletBinding()]
  [OutputType([System.Collections.Specialized.OrderedDictionary], [System.Object[]], [System.Object])]
  param (
    [Parameter(Mandatory = $true)]
    [AllowNull()]
    [AllowEmptyString()]
    [AllowEmptyCollection()]
    [object]$InputObject
  )

  if ($InputObject -is [System.Management.Automation.PSCustomObject]) {
    $sorted = [ordered]@{}
    foreach ($property in ($InputObject.PSObject.Properties | Sort-Object -Property Name)) {
      $sorted[$property.Name] = sortJsonProperties -InputObject $property.Value
    }
    return $sorted
  }
  if ($InputObject -is [array]) {
    $items = [System.Collections.Generic.List[object]]::new()
    foreach ($item in $InputObject) {
      $items.Add((sortJsonProperties -InputObject $item))
    }
    return , $items.ToArray()
  }
  return $InputObject
}

#function to compare two JSON strings and return the differences as a Markdown diff code block. An empty string is returned when there are no differences.
#The order of the properties is not significant in JSON, so properties are sorted by name and properties that have only been moved are not reported.
function buildJsonDiffMarkdown {
  [CmdletBinding()]
  [OutputType([string])]
  param (
    [Parameter(Mandatory = $true, HelpMessage = 'The original (older) JSON string. Lines that only exist here are prefixed with "-".')]
    [string]$ReferenceJson,

    [Parameter(Mandatory = $true, HelpMessage = 'The updated (newer) JSON string. Lines that only exist here are prefixed with "+".')]
    [string]$DifferenceJson,

    [Parameter(Mandatory = $false, HelpMessage = 'Dot-separated paths of the properties to exclude from the comparison.')]
    [AllowEmptyCollection()]
    [string[]]$IgnoreProperties = @('name', 'id', 'properties.versions'),

    [Parameter(Mandatory = $false, HelpMessage = 'The number of unchanged lines to display around each change.')]
    [ValidateRange(0, 100)]
    [int]$ContextLines = 3
  )

  #Remove the ignored properties and normalise the property order and formatting so only the actual content is compared
  $normalisedLines = foreach ($json in $ReferenceJson, $DifferenceJson) {
    $jsonObject = $json | ConvertFrom-Json -ErrorAction Stop
    foreach ($path in $IgnoreProperties) {
      $segments = $path -split '\.'
      $parent = $jsonObject
      foreach ($segment in ($segments | Select-Object -SkipLast 1)) {
        $parent = $parent.$segment
      }
      if ($null -ne $parent) {
        $parent.PSObject.Properties.Remove($segments[-1])
      }
    }
    , @((sortJsonProperties -InputObject $jsonObject | ConvertTo-Json -Depth 99) -split '\r?\n')
  }
  [string[]]$oldLines = $normalisedLines[0]
  [string[]]$newLines = $normalisedLines[1]
  #A trailing comma only indicates that another item follows, so it is excluded when comparing lines
  [string[]]$oldKeys = $oldLines -replace ',$'
  [string[]]$newKeys = $newLines -replace ',$'

  #Skip the identical lines at the start and the end to keep the comparison table small
  $start = 0
  while ($start -lt $oldLines.Count -and $start -lt $newLines.Count -and $oldKeys[$start] -ceq $newKeys[$start]) {
    $start++
  }
  $oldEnd = $oldLines.Count
  $newEnd = $newLines.Count
  while ($oldEnd -gt $start -and $newEnd -gt $start -and $oldKeys[$oldEnd - 1] -ceq $newKeys[$newEnd - 1]) {
    $oldEnd--
    $newEnd--
  }
  if ($start -eq $oldEnd -and $start -eq $newEnd) {
    Write-Verbose "[$(getCurrentUTCString)]: No differences found between the two JSON strings." -Verbose:($PSCmdlet.MyInvocation.BoundParameters["Verbose"].IsPresent -eq $true)
    return ''
  }

  #Longest common subsequence: each cell holds the number of matching lines from that position to the end of the changed region
  $oldCount = $oldEnd - $start
  $newCount = $newEnd - $start
  $lcs = [int[, ]]::new($oldCount + 1, $newCount + 1)
  for ($i = $oldCount - 1; $i -ge 0; $i--) {
    for ($j = $newCount - 1; $j -ge 0; $j--) {
      if ($oldKeys[$start + $i] -ceq $newKeys[$start + $j]) {
        $lcs[$i, $j] = $lcs[($i + 1), ($j + 1)] + 1
      } else {
        $lcs[$i, $j] = [Math]::Max($lcs[($i + 1), $j], $lcs[$i, ($j + 1)])
      }
    }
  }

  #Build the full list of lines with the diff prefixes
  $diffLines = [System.Collections.Generic.List[string]]::new()
  for ($k = 0; $k -lt $start; $k++) {
    $diffLines.Add("  $($newLines[$k])")
  }
  $i = 0
  $j = 0
  while ($i -lt $oldCount -or $j -lt $newCount) {
    if ($i -lt $oldCount -and $j -lt $newCount -and $oldKeys[$start + $i] -ceq $newKeys[$start + $j]) {
      $diffLines.Add("  $($newLines[$start + $j])")
      $i++
      $j++
    } elseif ($i -lt $oldCount -and ($j -ge $newCount -or $lcs[($i + 1), $j] -ge $lcs[$i, ($j + 1)])) {
      $diffLines.Add("- $($oldLines[$start + $i])")
      $i++
    } else {
      $diffLines.Add("+ $($newLines[$start + $j])")
      $j++
    }
  }
  for ($k = $newEnd; $k -lt $newLines.Count; $k++) {
    $diffLines.Add("  $($newLines[$k])")
  }

  #Only display the changed lines and their surrounding context
  $visibleLines = [System.Collections.Generic.HashSet[int]]::new()
  for ($k = 0; $k -lt $diffLines.Count; $k++) {
    if ($diffLines[$k][0] -ne ' ') {
      for ($c = $k - $ContextLines; $c -le $k + $ContextLines; $c++) {
        [void]$visibleLines.Add($c)
      }
    }
  }
  $output = [System.Collections.Generic.List[string]]::new()
  $output.Add('```diff')
  $isCollapsed = $false
  for ($k = 0; $k -lt $diffLines.Count; $k++) {
    if ($visibleLines.Contains($k)) {
      $output.Add($diffLines[$k])
      $isCollapsed = $false
    } elseif (-not $isCollapsed) {
      $output.Add('@@ ... @@')
      $isCollapsed = $true
    }
  }
  $output.Add('```')
  $output -join "`n"
}
