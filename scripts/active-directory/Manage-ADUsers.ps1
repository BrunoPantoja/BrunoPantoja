<#
.SYNOPSIS
Menu interativo para tarefas básicas de gerenciamento de contas do Active Directory.

.DESCRIPTION
Cria usuários, redefine senhas, habilita ou desabilita contas, desbloqueia contas
bloqueadas e consulta informações selecionadas. Operações de alteração usam
ShouldProcess para confirmação e suporte a -WhatIf.

.NOTES
Use somente em um domínio de laboratório ou ambiente autorizado. O operador
deve validar a OU e as permissões no ambiente antes de executar este script.
Senhas são solicitadas como SecureString e não são gravadas pelo script.
#>

#Requires -Modules ActiveDirectory

[CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'High')]
param()

Import-Module ActiveDirectory -ErrorAction Stop

function Read-RequiredText {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Prompt
    )

    $value = (Read-Host $Prompt).Trim()
    if ([string]::IsNullOrWhiteSpace($value)) {
        throw 'O valor informado não pode ficar vazio.'
    }

    return $value
}

function Assert-ValidSamAccountName {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$SamAccountName
    )

    if ($SamAccountName -notmatch '^[A-Za-z0-9._-]{1,20}$') {
        throw 'O nome de usuário deve ter de 1 a 20 caracteres: letras, números, ponto, hífen ou sublinhado.'
    }
}

function New-PortfolioADUser {
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'High')]
    param(
        [Parameter(Mandatory)]
        [string]$GivenName,

        [Parameter(Mandatory)]
        [string]$Surname,

        [Parameter(Mandatory)]
        [string]$SamAccountName,

        [Parameter(Mandatory)]
        [System.Security.SecureString]$InitialPassword
    )

    Assert-ValidSamAccountName -SamAccountName $SamAccountName
    if ([string]::IsNullOrWhiteSpace($GivenName) -or [string]::IsNullOrWhiteSpace($Surname)) {
        throw 'Nome e sobrenome são obrigatórios.'
    }

    if ($InitialPassword.Length -eq 0) {
        throw 'A senha inicial não pode ficar vazia.'
    }

    if ($PSCmdlet.ShouldProcess($SamAccountName, 'Criar usuário habilitado no Active Directory')) {
        New-ADUser `
            -Name "$GivenName $Surname" `
            -GivenName $GivenName `
            -Surname $Surname `
            -SamAccountName $SamAccountName `
            -AccountPassword $InitialPassword `
            -Enabled $true `
            -ErrorAction Stop

        Write-Host "Usuário '$SamAccountName' criado." -ForegroundColor Green
    }
}

function Reset-PortfolioADUserPassword {
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'High')]
    param(
        [Parameter(Mandatory)]
        [string]$SamAccountName,

        [Parameter(Mandatory)]
        [System.Security.SecureString]$NewPassword
    )

    Assert-ValidSamAccountName -SamAccountName $SamAccountName
    if ($NewPassword.Length -eq 0) {
        throw 'A nova senha não pode ficar vazia.'
    }

    if ($PSCmdlet.ShouldProcess($SamAccountName, 'Redefinir a senha da conta')) {
        Set-ADAccountPassword `
            -Identity $SamAccountName `
            -Reset `
            -NewPassword $NewPassword `
            -ErrorAction Stop

        Write-Host "Senha da conta '$SamAccountName' redefinida." -ForegroundColor Green
    }
}

function Enable-PortfolioADUser {
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'High')]
    param(
        [Parameter(Mandatory)]
        [string]$SamAccountName
    )

    Assert-ValidSamAccountName -SamAccountName $SamAccountName
    if ($PSCmdlet.ShouldProcess($SamAccountName, 'Habilitar a conta desabilitada')) {
        Enable-ADAccount -Identity $SamAccountName -ErrorAction Stop
        Write-Host "Conta '$SamAccountName' habilitada." -ForegroundColor Green
    }
}

function Disable-PortfolioADUser {
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'High')]
    param(
        [Parameter(Mandatory)]
        [string]$SamAccountName
    )

    Assert-ValidSamAccountName -SamAccountName $SamAccountName
    if ($PSCmdlet.ShouldProcess($SamAccountName, 'Desabilitar a conta')) {
        Disable-ADAccount -Identity $SamAccountName -ErrorAction Stop
        Write-Host "Conta '$SamAccountName' desabilitada." -ForegroundColor Green
    }
}

function Unlock-PortfolioADUser {
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'High')]
    param(
        [Parameter(Mandatory)]
        [string]$SamAccountName
    )

    Assert-ValidSamAccountName -SamAccountName $SamAccountName
    if ($PSCmdlet.ShouldProcess($SamAccountName, 'Desbloquear a conta bloqueada')) {
        Unlock-ADAccount -Identity $SamAccountName -ErrorAction Stop
        Write-Host "Conta '$SamAccountName' desbloqueada." -ForegroundColor Green
    }
}

function Get-PortfolioADUser {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$SamAccountName
    )

    Assert-ValidSamAccountName -SamAccountName $SamAccountName
    Get-ADUser `
        -Identity $SamAccountName `
        -Properties LastLogonDate, EmailAddress, LockedOut `
        -ErrorAction Stop |
        Select-Object Name, SamAccountName, Enabled, LockedOut, LastLogonDate, EmailAddress |
        Format-List
}

function Invoke-MenuOperation {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [scriptblock]$Action
    )

    try {
        & $Action
    }
    catch {
        Write-Error -Message "A operação falhou: $($_.Exception.Message)" -ErrorAction Continue
    }

    $null = Read-Host 'Pressione ENTER para continuar'
}

function Show-Menu {
    Clear-Host
    Write-Host 'Gerenciamento de contas do Active Directory' -ForegroundColor Cyan
    Write-Host 'Use somente em um ambiente autorizado.'
    Write-Host ''
    Write-Host '1. Criar usuário'
    Write-Host '2. Redefinir senha'
    Write-Host '3. Habilitar usuário desabilitado'
    Write-Host '4. Desabilitar usuário'
    Write-Host '5. Desbloquear usuário'
    Write-Host '6. Consultar usuário'
    Write-Host '7. Sair'
}

function Start-ADUserManagementMenu {
    do {
        Show-Menu
        $option = Read-Host 'Selecione uma opção'

        switch ($option) {
            '1' {
                Invoke-MenuOperation {
                    $givenName = Read-RequiredText 'Nome'
                    $surname = Read-RequiredText 'Sobrenome'
                    $samAccountName = Read-RequiredText 'Nome de usuário (sAMAccountName)'
                    $password = Read-Host 'Senha inicial' -AsSecureString
                    New-PortfolioADUser `
                        -GivenName $givenName `
                        -Surname $surname `
                        -SamAccountName $samAccountName `
                        -InitialPassword $password
                }
            }
            '2' {
                Invoke-MenuOperation {
                    $samAccountName = Read-RequiredText 'Nome de usuário (sAMAccountName)'
                    $password = Read-Host 'Nova senha' -AsSecureString
                    Reset-PortfolioADUserPassword `
                        -SamAccountName $samAccountName `
                        -NewPassword $password
                }
            }
            '3' {
                Invoke-MenuOperation {
                    $samAccountName = Read-RequiredText 'Nome de usuário (sAMAccountName)'
                    Enable-PortfolioADUser -SamAccountName $samAccountName
                }
            }
            '4' {
                Invoke-MenuOperation {
                    $samAccountName = Read-RequiredText 'Nome de usuário (sAMAccountName)'
                    Disable-PortfolioADUser -SamAccountName $samAccountName
                }
            }
            '5' {
                Invoke-MenuOperation {
                    $samAccountName = Read-RequiredText 'Nome de usuário (sAMAccountName)'
                    Unlock-PortfolioADUser -SamAccountName $samAccountName
                }
            }
            '6' {
                Invoke-MenuOperation {
                    $samAccountName = Read-RequiredText 'Nome de usuário (sAMAccountName)'
                    Get-PortfolioADUser -SamAccountName $samAccountName
                }
            }
            '7' {
                Write-Host 'Encerrando.'
            }
            default {
                Write-Warning 'Opção inválida. Escolha um número de 1 a 7.'
                $null = Read-Host 'Pressione ENTER para continuar'
            }
        }
    } while ($option -ne '7')
}

Start-ADUserManagementMenu
