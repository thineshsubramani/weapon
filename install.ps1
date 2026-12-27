# Windows uses Neovim's own config directory and an NTFS junction.
[CmdletBinding()]
param(
    [ValidateSet('nvim','all')][string]$Module = 'nvim',
    [switch]$Rollback,
    [switch]$Status,
    [switch]$DryRun
)
$ErrorActionPreference = 'Stop'
$flags = @()
if ($Status) { $flags += '--status' }
elseif ($DryRun) { $flags += '--dry-run' }
elseif ($Rollback) { $flags += '--undo' }
& nvim -l (Join-Path $PSScriptRoot 'install.lua') @flags
exit $LASTEXITCODE
