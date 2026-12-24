$ErrorActionPreference = 'Stop'
$env:SETUP_FILE = (Resolve-Path "$PSScriptRoot/../setup-dev.bat").Path
$texto = [IO.File]::ReadAllText($env:SETUP_FILE)
$script = [scriptblock]::Create($texto.Substring($texto.LastIndexOf('##PS-INICIO')))
$funcao = $script.Ast.Find({
    param($no)
    $no -is [Management.Automation.Language.FunctionDefinitionAst] -and $no.Name -eq 'Configurar-Neovim'
}, $true)
. ([scriptblock]::Create($funcao.Extent.Text))
$env:LOCALAPPDATA = Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString())
$conf = Join-Path $env:LOCALAPPDATA 'nvim'
try {
    New-Item -ItemType Directory -Path $conf | Out-Null
    Set-Content "$conf/antigo" 'backup'
    Configurar-Neovim
    if (!(Test-Path "$conf.bak-*/antigo")) { throw 'Backup ausente' }
    $meus = "$conf/lua/plugins/meus.lua"
    Set-Content $meus 'personalizado'
    Configurar-Neovim
    if ((Get-Content $meus) -ne 'personalizado') { throw 'Perdeu meus.lua' }
    if (!(Test-Path "$conf/verificar.lua")) { throw 'Verificador ausente' }
} finally {
    Remove-Item -LiteralPath $env:LOCALAPPDATA -Recurse -Force
}
