# Lume Linux

Distribuição Linux para PC (x86_64) baseada no Ubuntu 26.04 LTS, com desktop XFCE,
ícones Papirus e um personalizador próprio. Roda direto do pendrive ou do emulador
(modo live). **Ainda não tem instalador para o HD**, e o que for mudado se perde ao
desligar.

## Colocar no GitHub pelo Termux
Crie no GitHub um repositório **vazio** chamado `lume-linux` e rode:

    pkg install git unzip
    unzip lume-linux.zip
    cd lume-linux
    git remote add origin https://github.com/SEU_USUARIO/lume-linux.git
    git push -u origin main

Na senha, use um token do GitHub com as permissões `repo` e `workflow`.

## Gerar a ISO (GitHub Actions)
1. Aba **Actions** > **Construir ISO** > **Run workflow** > escolha `leve` ou `pc`.
2. Quando terminar, baixe a `.iso` na aba **Releases**.

Em um Linux (Ubuntu): `sudo ./construir.sh` (ou `sudo EDICAO=pc ./construir.sh`).

## Testar
- Limbo (Android): x86_64, 1024 MB de RAM ou mais, a ISO como CD-ROM, boot pelo CD.
  No menu, escolha **modo leve**.
- PC de verdade: gere a edição `pc` e grave num pendrive.

## Customizar
Menu > **Personalizar o Lume** (ou o atalho na barra): tema, ícones, fontes, botões
das janelas, efeitos, layout, altura, opacidade, cor e papel de parede.

Perfis prontos: Lume Escuro, Lume Claro, Doca, Lateral, Retro e Leve.

No terminal:

    lume-personalizar listar
    lume-personalizar aplicar doca
    lume-personalizar validar meu.perfil

O papel de parede padrão é o `wallpapers/samurai.jpg`.

Papéis de parede: coloque seus `.png`/`.jpg` em `wallpapers/` antes de gerar a ISO,
ou em `~/.config/lume/wallpapers/` com o sistema ligado.

## Laboratório (repositório de teste)
Edite `laboratorio/meu-perfil.perfil` e envie. No GitHub, o workflow
**Laboratorio de customizacao** confere o arquivo e gera fotos de todos os perfis
(baixe em Actions > a execução > *fotos-dos-perfis*).

Em um Linux com XFCE: `laboratorio/testar.sh`.

Quando gostar de um perfil, copie para `rootfs/usr/share/lume/perfis/` e ele passa a
vir dentro da ISO.
