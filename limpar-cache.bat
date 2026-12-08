@echo off
setlocal
chcp 65001 >nul
title Limpeza do Windows
set "SELF=%~f0"

net session >nul 2>&1
if errorlevel 1 (
    echo Pedindo permissao de administrador...
    powershell -NoProfile -Command "Start-Process -FilePath $env:SELF -Verb RunAs"
    if errorlevel 1 pause
    exit /b
)

powershell -NoProfile -ExecutionPolicy Bypass -Command "$t=[IO.File]::ReadAllText($env:SELF,[Text.Encoding]::UTF8); $m='#'+'#PS-INICIO'; $i=$t.LastIndexOf($m); Invoke-Expression $t.Substring($i)"
echo.
pause
exit /b

##PS-INICIO
# =====================================================================
#  LIMPEZA DO WINDOWS 10/11
#  Duplo clique -> clique "Sim" no pedido de administrador.
#  Apaga apenas arquivos temporarios e caches. Nao mexe em documentos,
#  Downloads, senhas, cookies, historico nem favoritos.
#  Arquivos em uso sao pulados (normal ver alguns que ficam).
# =====================================================================

[Console]::OutputEncoding = [Text.Encoding]::UTF8
$ErrorActionPreference = 'SilentlyContinue'
$ProgressPreference = 'SilentlyContinue'
$Inicio = Get-Date
$LogFile = Join-Path $env:USERPROFILE 'limpeza-log.txt'
$global:Feito = New-Object System.Collections.ArrayList

function Titulo([string]$t) {
    Write-Host ''
    Write-Host ('=' * 64) -ForegroundColor DarkCyan
    Write-Host "  $t" -ForegroundColor Cyan
    Write-Host ('=' * 64) -ForegroundColor DarkCyan
}

function Perguntar([string]$Texto, [string]$Padrao) {
    $r = (Read-Host "$Texto (S/N) [padrão: $Padrao]").Trim().ToUpper()
    if (-not $r) { $r = $Padrao }
    return $r.StartsWith('S')
}

function Livre { [math]::Round((Get-PSDrive -Name C).Free / 1GB, 2) }

function Esvaziar-Pasta([string]$Caminho, [string]$Nome) {
    if (-not (Test-Path -LiteralPath $Caminho)) { return }
    $antes = (Get-ChildItem -LiteralPath $Caminho -Recurse -Force -File | Measure-Object Length -Sum).Sum
    Get-ChildItem -LiteralPath $Caminho -Force | Remove-Item -Recurse -Force
    $depois = (Get-ChildItem -LiteralPath $Caminho -Recurse -Force -File | Measure-Object Length -Sum).Sum
    $mb = [math]::Round((([double]$antes) - ([double]$depois)) / 1MB, 0)
    if ($Nome) { Write-Host ("   {0,-45} {1,8} MB" -f $Nome, $mb) }
}

# ---------------------------------------------------------------------
# Perguntas (todas agora, depois pode sair de perto)
# ---------------------------------------------------------------------
Titulo 'Limpeza do Windows'
Write-Host 'Responda e depois deixe rodando. Enter = usa o padrão.' -ForegroundColor White
Write-Host ''
$qNavegadores = Perguntar 'Fechar Chrome/Edge/Brave/Firefox e limpar o cache deles? (abas voltam ao reabrir)' 'S'
$qLixeira     = Perguntar 'Esvaziar a Lixeira? (não dá para desfazer)' 'N'
$qDev         = Perguntar 'Limpar caches de programação (npm, pnpm, pip, uv)? Libera espaço, mas a próxima instalação baixa de novo' 'N'
$temWinOld    = Test-Path "$env:SystemDrive\Windows.old"
$qWinOld      = $false
if ($temWinOld) {
    $qWinOld = Perguntar 'Existe C:\Windows.old (versão anterior do Windows, costuma ter 10+ GB). Apagar? Você perde a opção de voltar para ela' 'N'
}
$qDisco       = Perguntar 'Otimizar o disco no final (TRIM no SSD / desfragmentar HD)?' 'S'

try { Start-Transcript -Path $LogFile -Append | Out-Null } catch { }
$LivreAntes = Livre
Write-Host ''
Write-Host "Espaço livre no C: antes: $LivreAntes GB" -ForegroundColor White

# ---------------------------------------------------------------------
# 1. Temporarios
# ---------------------------------------------------------------------
Titulo '1/8  Arquivos temporários'
Esvaziar-Pasta $env:TEMP                                   'Temp do usuário'
Esvaziar-Pasta "$env:SystemRoot\Temp"                      'Temp do Windows'
Esvaziar-Pasta "$env:LOCALAPPDATA\CrashDumps"              'Relatórios de travamento de apps'
Esvaziar-Pasta "$env:LOCALAPPDATA\D3DSCache"               'Cache de shaders (DirectX)'
Esvaziar-Pasta "$env:LOCALAPPDATA\NVIDIA\DXCache"          'Cache de shaders NVIDIA'
Esvaziar-Pasta "$env:LOCALAPPDATA\NVIDIA\GLCache"          'Cache OpenGL NVIDIA'
Esvaziar-Pasta "$env:LOCALAPPDATA\AMD\DxCache"             'Cache de shaders AMD'
Esvaziar-Pasta "$env:ProgramData\Microsoft\Windows\WER\ReportArchive" 'Relatórios de erro arquivados'
Esvaziar-Pasta "$env:ProgramData\Microsoft\Windows\WER\ReportQueue"   'Relatórios de erro na fila'
[void]$global:Feito.Add('Temporários do usuário e do sistema')

# ---------------------------------------------------------------------
# 2. Windows Update e Otimizacao de Entrega
# ---------------------------------------------------------------------
Titulo '2/8  Downloads antigos do Windows Update'
Write-Host '   Parando o Windows Update por alguns segundos...'
Stop-Service -Name wuauserv, bits, dosvc -Force
Start-Sleep -Seconds 2
Esvaziar-Pasta "$env:SystemRoot\SoftwareDistribution\Download" 'Instaladores de atualização já usados'
Start-Service -Name bits, wuauserv, dosvc
try { Delete-DeliveryOptimizationCache -Force -ErrorAction Stop; Write-Host '   Cache de Otimização de Entrega limpo' } catch { }
[void]$global:Feito.Add('Cache do Windows Update e Otimização de Entrega')

# ---------------------------------------------------------------------
# 3. Navegadores (so cache: nada de senha, cookie ou historico)
# ---------------------------------------------------------------------
Titulo '3/8  Cache dos navegadores'
if ($qNavegadores) {
    Stop-Process -Name chrome, msedge, brave, firefox -Force
    Start-Sleep -Seconds 2
    $chromiums = @{
        'Chrome' = "$env:LOCALAPPDATA\Google\Chrome\User Data"
        'Edge'   = "$env:LOCALAPPDATA\Microsoft\Edge\User Data"
        'Brave'  = "$env:LOCALAPPDATA\BraveSoftware\Brave-Browser\User Data"
    }
    foreach ($nav in $chromiums.Keys) {
        $ud = $chromiums[$nav]
        if (-not (Test-Path -LiteralPath $ud)) { continue }
        Esvaziar-Pasta (Join-Path $ud 'ShaderCache')   "$nav - cache de shaders"
        Esvaziar-Pasta (Join-Path $ud 'GrShaderCache') "$nav - cache gráfico"
        $perfis = Get-ChildItem -LiteralPath $ud -Directory | Where-Object { $_.Name -eq 'Default' -or $_.Name -like 'Profile *' }
        foreach ($p in $perfis) {
            foreach ($sub in 'Cache', 'Code Cache', 'GPUCache') {
                Esvaziar-Pasta (Join-Path $p.FullName $sub) "$nav ($($p.Name)) - $sub"
            }
        }
    }
    $ff = "$env:LOCALAPPDATA\Mozilla\Firefox\Profiles"
    if (Test-Path -LiteralPath $ff) {
        Get-ChildItem -LiteralPath $ff -Directory | ForEach-Object {
            Esvaziar-Pasta (Join-Path $_.FullName 'cache2') "Firefox ($($_.Name))"
        }
    }
    [void]$global:Feito.Add('Cache dos navegadores (senhas, cookies e histórico mantidos)')
} else {
    Write-Host '   Pulado.'
}

# ---------------------------------------------------------------------
# 4. Limpeza de Disco do proprio Windows (modo automatico)
# ---------------------------------------------------------------------
Titulo '4/8  Limpeza de Disco do Windows (pode abrir uma janelinha)'
$vc = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\VolumeCaches'
$categorias = @(
    'Active Setup Temp Folders', 'BranchCache', 'D3D Shader Cache', 'Delivery Optimization Files',
    'Diagnostic Data Viewer database files', 'Downloaded Program Files', 'Internet Cache Files',
    'Old ChkDsk Files', 'Setup Log Files', 'System error memory dump files',
    'System error minidump files', 'Temporary Files', 'Temporary Setup Files', 'Temporary Sync Files',
    'Thumbnail Cache', 'Upgrade Discarded Files', 'Windows Error Reporting Files', 'Windows Upgrade Log Files'
)
if ($qWinOld) { $categorias += 'Previous Installations' }
# Garante que NADA disso seja marcado: a pasta Downloads, a Lixeira (tratada a parte)
# e os arquivos que o Windows usa para "Restaurar o PC".
$nunca = @('DownloadsFolder', 'Recycle Bin', 'Windows ESD installation files')
Get-ChildItem $vc | ForEach-Object { Remove-ItemProperty -Path $_.PSPath -Name 'StateFlags0777' }
foreach ($c in $categorias) {
    $k = Join-Path $vc $c
    if ((Test-Path $k) -and ($nunca -notcontains $c)) { New-ItemProperty -Path $k -Name 'StateFlags0777' -Value 2 -PropertyType DWord -Force | Out-Null }
}
Start-Process -FilePath "$env:SystemRoot\System32\cleanmgr.exe" -ArgumentList '/sagerun:777' -Wait
Get-ChildItem $vc | ForEach-Object { Remove-ItemProperty -Path $_.PSPath -Name 'StateFlags0777' }
Write-Host '   OK'
[void]$global:Feito.Add('Limpeza de Disco (miniaturas, relatórios de erro, logs, dumps)')
if ($qWinOld) { [void]$global:Feito.Add('Windows.old removido') }

# ---------------------------------------------------------------------
# 5. Componentes antigos do Windows (atualizacoes substituidas)
# ---------------------------------------------------------------------
Titulo '5/8  Removendo versões antigas de atualizações (DISM — pode demorar 5 a 30 min)'
Dism.exe /Online /Cleanup-Image /StartComponentCleanup /NoRestart
[void]$global:Feito.Add('Componentes antigos de atualizações (DISM)')

# ---------------------------------------------------------------------
# 6. Lixeira, DNS e caches de programacao
# ---------------------------------------------------------------------
Titulo '6/8  Lixeira, DNS e extras'
if ($qLixeira) {
    Clear-RecycleBin -Force
    Write-Host '   Lixeira esvaziada'
    [void]$global:Feito.Add('Lixeira esvaziada')
}
ipconfig /flushdns | Out-Null
Write-Host '   Cache de DNS limpo'
[void]$global:Feito.Add('Cache de DNS')

if ($qDev) {
    if (Get-Command npm  -ErrorAction SilentlyContinue) { npm cache clean --force; Write-Host '   npm: cache limpo' }
    if (Get-Command pnpm -ErrorAction SilentlyContinue) { pnpm store prune;       Write-Host '   pnpm: pacotes não usados removidos' }
    if (Get-Command uv   -ErrorAction SilentlyContinue) { uv cache prune;         Write-Host '   uv: cache podado' }
    if (Get-Command pip  -ErrorAction SilentlyContinue) { pip cache purge;        Write-Host '   pip: cache limpo' }
    [void]$global:Feito.Add('Caches de programação')
}

# ---------------------------------------------------------------------
# 7. Otimizacao do disco
# ---------------------------------------------------------------------
Titulo '7/8  Otimizando o disco C:'
if ($qDisco) {
    $tipo = (Get-PhysicalDisk | Where-Object { $_.DeviceId -eq ((Get-Partition -DriveLetter C).DiskNumber) }).MediaType
    if ($tipo -eq 'HDD') { Write-Host '   HD detectado: desfragmentar pode levar bastante tempo. Pode usar o PC enquanto isso.' -ForegroundColor Yellow }
    elseif ($tipo -eq 'SSD') { Write-Host '   SSD detectado: só envia o TRIM, leva poucos segundos.' }
    else { $tipo = 'tipo não identificado'; Write-Host '   O Windows escolhe sozinho o jeito certo para o seu disco.' }
    defrag.exe C: /O /H
    [void]$global:Feito.Add("Disco otimizado ($tipo)")
} else {
    Write-Host '   Pulado.'
}

# ---------------------------------------------------------------------
# 8. O que mais pesa: programas que abrem junto com o Windows
# ---------------------------------------------------------------------
Titulo '8/8  Programas que abrem junto com o Windows'
Write-Host '   Estes iniciam sozinhos e deixam o boot e o PC mais lentos.' -ForegroundColor White
Write-Host '   Para desativar os que não usa: Ctrl+Shift+Esc > aba "Inicializar" > clique com o botão direito > Desabilitar.' -ForegroundColor White
Write-Host ''
Get-CimInstance Win32_StartupCommand | Sort-Object Name -Unique | ForEach-Object {
    Write-Host ("   - {0}" -f $_.Name)
}

# ---------------------------------------------------------------------
# Resumo
# ---------------------------------------------------------------------
$LivreDepois = Livre
$liberado = [math]::Round($LivreDepois - $LivreAntes, 2)
$tempo = [math]::Round(((Get-Date) - $Inicio).TotalMinutes, 1)
Titulo 'RESUMO'
$global:Feito | ForEach-Object { Write-Host "  + $_" -ForegroundColor Green }
Write-Host ''
Write-Host "  Espaço livre antes:  $LivreAntes GB"
Write-Host "  Espaço livre agora:  $LivreDepois GB"
Write-Host "  Liberado:            $liberado GB   (em $tempo min)" -ForegroundColor Green
Write-Host ''
Write-Host '  Reinicie o PC para terminar de apagar o que estava em uso.' -ForegroundColor Yellow
Write-Host "  Log: $LogFile" -ForegroundColor DarkGray
try { Stop-Transcript | Out-Null } catch { }
