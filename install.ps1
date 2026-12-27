# Windows uses Neovim's own config directory and an NTFS junction.
[CmdletBinding()]
param(
    [ValidateSet('nvim','all')][string]$Module = 'nvim',
    [switch]$Beta,
    [switch]$Legacy,
    [switch]$Doctor,
    [switch]$Rollback,
    [switch]$Status,
    [switch]$DryRun
)
$ErrorActionPreference = 'Stop'
$flags = @()
if ($Legacy) { $flags += '--legacy' }
elseif ($Beta) { $flags += '--default' }
if ($Doctor) { $flags += '--doctor' }
elseif ($Status) { $flags += '--status' }
elseif ($DryRun) { $flags += '--dry-run' }
elseif ($Rollback) { $flags += '--undo' }
& nvim -l (Join-Path $PSScriptRoot 'install.lua') @flags
exit $LASTEXITCODE
