# Gerenciamento de contas do Active Directory

Script interativo em PowerShell para operações básicas sobre uma conta por vez. Esta versão organiza o Gist original, acrescenta validação e confirmações e corrige o desbloqueio para usar `Unlock-ADAccount`.

## Requisitos

- Windows PowerShell 5.1.
- Módulo PowerShell `ActiveDirectory`, normalmente instalado por meio das ferramentas RSAT.
- Conectividade com um domínio de laboratório ou outro ambiente explicitamente autorizado.
- Uma conta autorizada com as permissões mínimas necessárias para a operação escolhida.

O script não define domínio, OU, credenciais ou senhas no código. A criação usa a localização padrão configurada no Active Directory; valide a configuração do seu laboratório antes de usar.

## Utilização

Abra uma sessão do PowerShell na pasta do script e execute:

```powershell
.\Manage-ADUsers.ps1
```

O menu permite criar usuário, redefinir senha, habilitar conta desabilitada, desabilitar conta, desbloquear conta bloqueada e consultar informações selecionadas. Senhas são solicitadas como `SecureString`; não as inclua em argumentos, arquivos ou logs.

Para inspecionar as operações de alteração sem executá-las, inicie o menu com `-WhatIf`:

```powershell
.\Manage-ADUsers.ps1 -WhatIf
```

As alterações pedem confirmação antes de continuar. `-WhatIf` não substitui testes em laboratório nem a revisão do alvo e das permissões.

## Segurança e limitações

- Use apenas em ambiente de teste autorizado. Não execute em produção sem revisão e aprovação próprias.
- O script não solicita nem armazena credenciais; usa a identidade da sessão atual do Windows.
- O `sAMAccountName` é limitado a 20 caracteres e a letras ASCII, números, ponto, hífen e sublinhado.
- Habilitar uma conta desabilitada e desbloquear uma conta bloqueada são operações distintas.
- A consulta retorna somente nome, identificador, estado, bloqueio, último logon e e-mail.
- A política de senha é aplicada pelo domínio; este script não valida requisitos específicos de uma organização.

## Revisão e testes

As operações não foram executadas durante a preparação desta documentação. Antes de qualquer uso, faça revisão por pares e teste em um domínio de laboratório autorizado, incluindo confirmação, cancelamento e `-WhatIf`.
